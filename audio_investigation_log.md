# SM-T590 (`gta2xlwifi`) VoIP Audio Investigation & Fix Log

**Date:** 2026-12-31  
**Device:** Samsung Galaxy Tab A 10.5 (2018) Wi-Fi (`SM-T590` / `gta2xlwifi`, serial `b68d9652`)  
**ROM / Kernel:** LineageOS `24.0-20261028-UNOFFICIAL-gta2xlwifi` (Android 17), `4.9.337-perf+`, KernelSU / ReSukiSU  
**Repo:** `gta2xlwifi-voip-mic-fix` (`v1.0.0` → `v1.1.0`, latest commit `76c5d5e`)

---

## 1. What We Discovered

### Module was not installed on the tablet
- `/data/adb/modules/` only contained `aosp_swipe_lib`, `auto_shutdown`, `meta-overlayfs`, and `stevenblock`.
- `/vendor/etc/mixer_paths.xml` was stock (`102,610` bytes, MD5 `f586b2a1da1f9438eca7fa6a9f06c0fc`).
- `dumpsys appops` showed Google Meet (`com.google.android.apps.tachyon`) last accessed `RECORD_AUDIO` on **2026-12-16 18:01:02** (`2m9s600ms`), and `org.lineageos.recorder` on **2026-12-28 11:49:19** (`27m18s`). `meta-overlayfs/mnt` was created on `2026-12-19 21:06`, so the module may have been present on Dec 16 and removed later.

### Broken hardware speaker echo-cancellation reference (`EC_REF`)
- Both stock `/vendor/etc/mixer_paths.xml` and `v1.0.0` of this repo set `AUDIO_REF_EC_UL1 MUX = PRI_TDM_RX_0` in `echo-reference speaker` and `echo-reference-voip speaker`.
- Verified via live `tinymix`, `/proc/device-tree/soc/qcom,msm-dai-tdm-pri-rx/`, and DAPM debugfs:
  - All four `tfa98xx` speaker amps (`6-0034`..`6-0037`) run on **`PRI_TDM_RX_0`** (`Primary TDM0 Playback`).
  - `PRI_TDM_RX_1` is **not** connected to any speaker DAI link.
  - The kernel's `AUDIO_REF_EC_UL1 MUX` enum **omits `PRI_TDM_RX_0`** (`None ... PRI_TDM_RX_1 QUIN_MI2S_RX`), and `VOC_EXT_EC MUX` only exposes TX interfaces.
- Boot logs explicitly printed twice:
  - `W audio_route: unknown enum value string PRI_TDM_RX_0 for ctl AUDIO_REF_EC_UL1 MUX`
- Result: DSP Fluence AEC received no speaker echo reference signal (`None`).

### Unused AOSP WebRTC software AEC/NS
- Stock `/vendor/etc/audio_effects.xml` routed `voice_communication` `aec` and `ns` to `libqcomvoiceprocessing.so` (`0f8d0d2a-59e5-45fe-b6e4-248c8a799109` / `1d97bb0b-9e2f-4403-9ae3-58c2554306f8`), a thin wrapper expecting DSP-side Fluence AEC (and referencing optional `/vendor/lib/soundfx/libqcomvoiceprocessingdescriptors.so`, which is absent).
- Full AOSP WebRTC AEC3/NS/AGC (`/vendor/lib/soundfx/libaudiopreprocessing.so` and `/vendor/lib64/soundfx/libaudiopreprocessing.so`) was already present on the device, just unused.

### Dual-mic stereo & boosted gain in `v1.0.0`
- `v1.0.0` mapped `voice-speaker-mic` / `voice-speaker-dmic-ef` to `speaker-mic` / `speaker-dmic-endfire` (dual-mic `L/R`, `MI2S_TX Channels = Two`) and bumped `Mono ADC Left/Right Capture Volume` from `47` to `57`.
- Per `audio_platform_info.xml`, `builtin_mic_1` and `builtin_mic_2` are ~14.3 cm apart (~0.42 ms acoustic delay) — prone to comb-filtering/hollowness if uncalibrated, and gain `57` increases speaker bleed.

### Other minor kernel/HAL observations (not changed)
- `Voip_Tx Mixer QUIN_MI2S_TX_Voip` does not exist in the kernel (`audio_route` warning at boot).
- No stuck loopback switches or background recorders were active.
- `STREAM_VOICE_CALL` volume is at `15/15` (max), `STREAM_MUSIC` at `13/25`, `STREAM_RING` at `7/7`, `STREAM_ALARM` at `6/7`.

---

## 2. What We Changed & Did

### Module changes (`v1.1.0`)
1. Added `system/vendor/etc/audio_effects.xml` switching `voice_communication` preprocessing to `libaudiopreprocessing.so` with UUIDs verified directly inside the tablet's library:
   - `aec`: `bb392ec0-8d4d-11e0-a896-0002a5d5c51b`
   - `ns`: `c06c8400-8e06-11e0-9cb6-0002a5d5c51b`
2. Updated `system/vendor/etc/mixer_paths.xml` so `voice-mic`, `voice-dmic-ef`, `voice-speaker-mic`, and `voice-speaker-dmic-ef` all route to mono `handset-mic` (`L/L`) at stock capture gain (`47`).
3. Updated `module.prop`, `build.py`, `customize.sh`, `post-fs-data.sh`, `uninstall.sh`, and `README.md` to package, install, bind-mount, and clean up both `mixer_paths.xml` and `audio_effects.xml`.

### Build, install, reboot
- Rebuilt `gta2xlwifi-voip-mic-fix.zip` (`11,362` bytes).
- Installed via `/data/adb/ksud module install` and rebooted the tablet.
- Verified staged SELinux contexts (`u:object_r:vendor_configs_file:s0`) and mode (`0644`); the two `chcon: invalid context: 0644` messages printed during install were harmless.

### Git & GitHub release
- Committed & pushed `f34c252` (`v1.1.0: switch VoIP AEC/NS to WebRTC and route speaker mic to mono handset-mic`).
- Created GitHub release **v1.1.0** with `gta2xlwifi-voip-mic-fix.zip` attached:
  https://github.com/elonuziel/gta2xlwifi-voip-mic-fix/releases/tag/v1.1.0
- Restored `*.zip` in `.gitignore` and untracked `gta2xlwifi-voip-mic-fix.zip` in `76c5d5e` (`Ignore and untrack release zip`).

---

## 3. Current Audio / Sound / Mic Health Check

| Check | Status | Details |
| :--- | :--- | :--- |
| Module active | PASS | `gta2xlwifi_voip_mic_fix v1.1.0` (`versionCode: 110`), `enabled: true` |
| Overlays mounted | PASS | Both `/vendor/etc/mixer_paths.xml` and `/vendor/etc/audio_effects.xml` bind-mounted from `/dev/block/mmcblk0p47`, `0644 root:root`, `u:object_r:vendor_configs_file:s0` |
| Exact file hashes | PASS | `mixer_paths.xml`: `ebbbc9f8f6afb0cabb281039e117a228`<br>`audio_effects.xml`: `e1a8ab86635e0878df42bf06cb64794d` |
| XML integrity | PASS | `mixer_paths.xml` (`476` paths, `0` missing target refs); `audio_effects.xml` (`voice_communication` → WebRTC `aec` + `ns`) |
| Audio services | PASS | `android.hardware.audio.service` (PID `994`) & `audioserver` (PID `1038`) running; `Hardware status: 0`; `Errors: 0` on all output threads |
| WebRTC AEC/NS loaded | PASS | `/vendor/lib/soundfx/libaudiopreprocessing.so` mapped in PID `994`; `libqcomvoiceprocessing.so` not loaded |
| SELinux denials | PASS | `none` |
| Idle mic/loopback state | PASS | `Main/Sub/Headset Mic Switch` = `Off`; `Stereo1/Mono ADC` loopback switches = `Off`; `MI2S_TX Channels` = `One`; `Mono/STO1 ADC` volumes = `47`; `IF1_1 01 ADC Swap Mux` = `L/L` |
| Live call test | PENDING | Requires a real Google Meet / VoIP call with another person to confirm acoustically |
| Minor note | INFO | `STREAM_VOICE_CALL` is at `15/15` (max) — lowering slightly can help reduce acoustic speaker bleed if any remains |
