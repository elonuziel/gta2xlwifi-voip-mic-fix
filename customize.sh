#!/system/bin/sh
# KernelSU / APatch / Magisk installer hook

SKIPUNZIP=0

ui_print "************************************************"
ui_print "  SM-T590 (gta2xlwifi) VoIP Mic Fix v1.0.0      "
ui_print "************************************************"

if [ -f "$MODPATH/system/vendor/etc/mixer_paths.xml" ]; then
    set_perm "$MODPATH/system/vendor/etc/mixer_paths.xml" 0 0 0644
    chcon u:object_r:vendor_configs_file:s0 "$MODPATH/system/vendor/etc/mixer_paths.xml" 2>/dev/null || true
fi

set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
ui_print "- Installed mixer_paths.xml overlay and boot hook"
