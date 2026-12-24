# Sourced by the module installer.
if [ "$API" -lt 28 ]; then
  abort "! Android 9 or newer is needed"
fi
set_perm "$MODPATH/optimiser.sh" 0 0 0755
# Nothing here depends on boot (no mounts, no boot scripts), so ask KernelSU to
# make this version live right away. Managers without hot install ignore it.
export MODULE_HOT_INSTALL_REQUEST=true
if [ "$KSU_HAS_HOT_INSTALL" = true ]; then
  ui_print "- No reboot needed"
else
  ui_print "- This root manager needs a reboot to finish"
fi
ui_print "- Open App Optimiser in your root manager to pick apps"
ui_print "- Nothing runs by itself, now or at boot"
