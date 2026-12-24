# Android-App-Optimiser

KernelSU Next module with a WebUI for optimising chosen apps with Android's own
`cmd package compile`. No system files or app data are changed, and nothing runs at boot.

- Build: `cd module && zip -r9 ../App-Optimiser.zip .`
- Test: `node test/run.js` (needs `mksh` and Playwright; uses fake Android commands)
