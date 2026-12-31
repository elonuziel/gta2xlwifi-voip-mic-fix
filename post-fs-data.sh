#!/system/bin/sh
# Ensure patched audio configs are bind-mounted before vendor.audio-hal starts,
# even on KernelSU / ReSukiSU setups without a metamodule (overlayfs/magic_mount).

MODDIR=${0%/*}

bind_vendor_cfg() {
    SRC="$MODDIR/system/vendor/etc/$1"
    DST="/vendor/etc/$1"

    [ -f "$SRC" ] || return 0
    [ -f "$DST" ] || return 0

    # Skip if already mounted by a metamodule, Magisk, or earlier hook
    if grep -q " $DST " /proc/mounts 2>/dev/null; then
        return 0
    fi

    chmod 0644 "$SRC" 2>/dev/null || true
    chown 0:0 "$SRC" 2>/dev/null || true
    chcon u:object_r:vendor_configs_file:s0 "$SRC" 2>/dev/null || true
    mount --bind "$SRC" "$DST" 2>/dev/null || true
}

bind_vendor_cfg mixer_paths.xml
bind_vendor_cfg audio_effects.xml
