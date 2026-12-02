#!/system/bin/sh
# Ensure patched mixer_paths.xml is bind-mounted before vendor.audio-hal starts,
# even on KernelSU / ReSukiSU setups without a metamodule (overlayfs/magic_mount).

MODDIR=${0%/*}
SRC="$MODDIR/system/vendor/etc/mixer_paths.xml"
DST="/vendor/etc/mixer_paths.xml"

[ -f "$SRC" ] || exit 0
[ -f "$DST" ] || exit 0

# Skip if already mounted by a metamodule, Magisk, or earlier hook
if grep -q " $DST " /proc/mounts 2>/dev/null; then
    exit 0
fi

chmod 0644 "$SRC" 2>/dev/null || true
chown 0:0 "$SRC" 2>/dev/null || true
chcon u:object_r:vendor_configs_file:s0 "$SRC" 2>/dev/null || true
mount --bind "$SRC" "$DST" 2>/dev/null || true
