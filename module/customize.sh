# Sourced by the module installer.
if [ "$API" -lt 28 ]; then
  abort "! Android 9 or newer is needed"
fi
set_perm "$MODPATH/optimiser.sh" 0 0 0755
# Nothing here depends on boot (no mounts, no boot scripts), so ask KernelSU to
# make this version live right away.
export MODULE_HOT_INSTALL_REQUEST=true
if [ "$KSU_HAS_HOT_INSTALL" = true ]; then
  ui_print "- No reboot needed"
else
  # Older managers keep the new files staged until a reboot. Put the two parts that
  # matter in place now; the reboot later swaps in the same files.
  LIVE=${NVBASE:-/data/adb}/modules/app_optimiser
  # The script is replaced by rename, so a run in progress keeps its own copy.
  if mkdir -p "$LIVE" && rm -rf "$LIVE/webroot" && cp -af "$MODPATH/webroot" "$LIVE/webroot" &&
    cp -af "$MODPATH/optimiser.sh" "$LIVE/optimiser.sh.new" && mv -f "$LIVE/optimiser.sh.new" "$LIVE/optimiser.sh"; then
    ui_print "- Ready to use now, no reboot needed"
    ui_print "- It may be marked as updated until your next reboot"
  else
    ui_print "- Please reboot to finish"
  fi
fi
ui_print "- Open App Optimiser in your root manager to pick apps"
ui_print "- Nothing runs by itself, now or at boot"
