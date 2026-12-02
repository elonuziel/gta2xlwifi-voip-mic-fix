#!/system/bin/sh
DST="/vendor/etc/mixer_paths.xml"
if grep -q " $DST " /proc/mounts 2>/dev/null; then
    umount "$DST" 2>/dev/null || true
fi
