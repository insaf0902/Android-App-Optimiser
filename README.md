# Android-App-Optimiser

A KernelSU Next module that lets you pick apps and optimise them with one tap, using
Android's own app compiler (`cmd package compile`). Some apps may open a little faster.

It changes no system files or app data, and nothing runs at boot.

## Install

1. Download `App-Optimiser-v1.0.0.zip` from [Releases](https://github.com/insaf0902/Android-App-Optimiser/releases).
2. In KernelSU Next, open **Modules**, install the ZIP and reboot.
3. Open **App Optimiser** from the Modules list, tick some apps and tap **Optimise**.

Needs Android 9 or newer and a root manager that supports module WebUIs.
Tested on a Redmi 23090RA98C with Android 16 (HyperOS 3) and KernelSU Next.

## Actions

| Action | What it does |
|---|---|
| Optimise | Optimises the parts of each app you use. Best for almost everything. |
| Optimise fully | Optimises the whole app. Takes longer and uses more storage. |
| Undo | Puts the app back to how Android had it after install. |

An app can still say "Not optimised" after a successful run if Android has not yet
learned how you use it. Use the app for a few days and try again.

To remove the module, uninstall it in KernelSU Next and reboot. Apps stay optimised
unless you use **Undo** first.

## Development

- Build: `cd module && zip -r9 ../App-Optimiser.zip .`
- Test: `node test/run.js` (needs `mksh` and Playwright; uses fake Android commands)

## Licence

[MIT](LICENSE)
