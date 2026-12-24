# Sourced by the module installer.
if [ "$API" -lt 28 ]; then
  abort "! Android 9 or newer is needed"
fi
set_perm "$MODPATH/optimiser.sh" 0 0 0755
ui_print "- Open App Optimiser in your root manager to pick apps"
ui_print "- Nothing runs by itself, now or at boot"
