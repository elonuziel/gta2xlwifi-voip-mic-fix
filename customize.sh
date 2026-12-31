#!/system/bin/sh
# KernelSU / APatch / Magisk installer hook

SKIPUNZIP=0

ui_print "************************************************"
ui_print "  SM-T590 (gta2xlwifi) VoIP Mic Fix v1.1.1      "
ui_print "************************************************"

for f in mixer_paths.xml audio_effects.xml; do
    if [ -f "$MODPATH/system/vendor/etc/$f" ]; then
        set_perm "$MODPATH/system/vendor/etc/$f" 0 0 0644
        chcon u:object_r:vendor_configs_file:s0 "$MODPATH/system/vendor/etc/$f" 2>/dev/null || true
    fi
done

set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
ui_print "- Installed mixer_paths.xml and audio_effects.xml overlays"
