// Runs the real backend under mksh with fake Android commands, driven by the real page.
const { chromium } = require('playwright'), { execFile, execFileSync } = require('child_process');
const fs = require('fs'), os = require('os'), path = require('path'), assert = require('assert');
const root = path.resolve(__dirname, '..'), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'opt-'));
const env = { ...process.env, PATH: __dirname + '/bin:' + process.env.PATH, FAKE: tmp, APP_OPTIMISER_STATE: tmp + '/state' };
const S = root + '/module/optimiser.sh';
const run = (...a) => execFileSync('mksh', [S, ...a], { env, encoding: 'utf8', stdio: 'pipe' });
const bad = (...a) => { try { run(...a); } catch (e) { return e.stderr; } assert.fail('accepted: ' + a); };
(async () => {
  for (const p of ['a;id', '$(id)', '-a', 'a/b']) assert.match(bad('start', 'speed', p), /bad package/);
  assert.match(bad('start', 'evil', 'a.b'), /unknown mode/); assert.match(bad('start', 'speed'), /no apps/);
  assert.match(run('status'), /running 0/);
  // stale lock whose pid belongs to an unrelated live process
  fs.mkdirSync(tmp + '/state/lock', { recursive: true }); fs.writeFileSync(tmp + '/state/lock/pid', process.pid + '\n');
  assert.match(run('status'), /running 0/);
  run('start', 'speed-profile', 'com.f.maps', 'com.f.maps'); assert.match(bad('start', 'speed', 'com.f.maps'), /already running/);
  assert.match(run('status'), /running 1/); run('stop');
  await new Promise(r => setTimeout(r, 1800));
  const st = run('status'); assert.match(st, /running 0/); assert.equal((st.match(/result/g) || []).length, 1);
  fs.rmSync(tmp + '/state', { recursive: true });

  const b = await chromium.launch(), page = await b.newPage({ viewport: { width: 400, height: 780 }, deviceScaleFactor: 2, colorScheme: process.argv[2] || 'dark' });
  const errs = []; page.on('pageerror', e => errs.push(e.message));
  await page.exposeFunction('__run', (cmd, cb) => new Promise(r => execFile('mksh', ['-c', cmd], { env }, (e, o, er) => r([e ? e.code : 0, o, er]))));
  await page.addInitScript(dir => { window.ksu = {
    exec: (c, o, cb) => __run(c).then(a => window[cb](...a)), moduleInfo: () => JSON.stringify({ moduleDir: dir }),
    getPackagesInfo: j => JSON.stringify(JSON.parse(j).map(p => ({ packageName: p, appLabel: { 'com.f.maps': 'Maps', 'com.f.music': 'Music', 'com.f.broken': 'Broken <i>app</i>', 'com.f.camera': 'Camera' }[p] }))) };
  }, root + '/module');
  const t = id => page.textContent('#' + id), wait = (id, s) => page.waitForFunction(([i, s]) => document.getElementById(i).textContent.includes(s), [id, s], { timeout: 9000 });
  await page.goto('file://' + root + '/module/webroot/index.html');
  await page.waitForSelector('#apps li'); assert.equal(await page.locator('#apps li').count(), 3);
  assert.match(await page.locator('li', { hasText: 'Music' }).innerText(), /Not optimised/);
  assert.match(await page.locator('li', { hasText: 'Maps' }).innerText(), /\bOptimised/);
  await page.fill('#search', 'mus'); assert.equal(await page.locator('#apps li').count(), 1); await page.fill('#search', '');
  await page.click('#all'); assert.match(await t('go'), /Optimise 3 apps/);
  await page.click('#go'); await wait('headline', '1 of 3'); await page.screenshot({ path: tmp + '/run.png' });
  await page.reload(); await wait('headline', 'Working');        // closing the screen must not stop it
  await wait('headline', 'Finished: 2 of 3 done'); assert.match(await t('fails'), /not<\/b> compilable/);
  await page.waitForFunction(() => /Music.*\n?.*Optimised/s.test(document.getElementById('apps').innerText) && !/Not optimised/.test([...document.querySelectorAll('li')].find(l => l.innerText.includes('Music') ).innerText));
  await page.screenshot({ path: tmp + '/done.png' });
  await page.selectOption('#mode', 'reset'); await page.click('li:has-text("Music") label'); await page.click('#go'); await wait('headline', '1 of 1 undone');
  await page.selectOption('#type', 's'); assert.equal(await page.locator('#apps li').count(), 1);
  await page.selectOption('#type', 'u'); await page.selectOption('#mode', 'speed'); await page.click('#all'); await page.click('#go'); await wait('go', 'Stop'); await page.click('#go'); await wait('headline', 'Stopped');
  assert.equal(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), true); assert.deepEqual(errs, []);
  await b.close(); console.log('PASS', tmp); console.log(fs.readFileSync(tmp + '/calls', 'utf8'));
})().catch(e => { console.error(e); process.exit(1); });
