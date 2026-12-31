#!/system/bin/sh
for f in mixer_paths.xml audio_effects.xml; do
    DST="/vendor/etc/$f"
    if grep -q " $DST " /proc/mounts 2>/dev/null; then
        umount "$DST" 2>/dev/null || true
    fi
done
