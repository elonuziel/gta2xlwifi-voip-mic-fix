# SM-T590 (`gta2xlwifi`) VoIP Mic Fix

A lightweight KernelSU / APatch / Magisk module that fixes broken microphone input during VoIP and video calls (Google Meet, WhatsApp, Telegram, Zoom etc.) on **Samsung Galaxy Tab A 10.5 (2018) Wi-Fi (`SM-T590` / `gta2xlwifi`)** unofficial LineageOS builds.

## Disclosure

This module was put together with AI assistance (analysis, module packaging and scripts) and tested by the author on an SM-T590. Please review the mixer path mappings before use; not every mapping is guaranteed correct for every setup.

## Root Cause

On some `SM-T590` LineageOS builds, `/vendor/lib64/hw/audio.primary.msm8953.so` routes VoIP / speakerphone / wired-headset / camcorder audio capture through standard Qualcomm mixer path names:

- `voice-speaker-mic`
- `voice-speaker-dmic-ef`
- `voice-dmic-ef`
- `voice-mic`
- `voice-headset-mic`
- `headset-mic`
- `camcorder-mic`
- `unprocessed-mic` / `unprocessed-stereo-mic` / `unprocessed-headset-mic`

The stock `/vendor/etc/mixer_paths.xml` only defines Samsung-style names (`main-mic`, `speaker-mic`, `speaker-dmic-endfire`, `dmic-endfire`, `ear-mic`, `camcorder-main-mic`, `voice-call-*`, etc.), so local recording works while communication-mode apps fail to enable the RT5665 DMIC/headset input path.

Additionally, on `SM-T590` LineageOS builds (`4.9.337-perf+`):

- Speaker playback routes through `PRI_TDM_RX_0`, which is missing from the kernel's `AUDIO_REF_EC_UL1 MUX` enum (`PRI_TDM_RX_1` is unconnected to any speaker DAI link). As a result, `/vendor/etc/mixer_paths.xml`'s `echo-reference speaker` / `echo-reference-voip speaker` paths fail silently (`unknown enum value string PRI_TDM_RX_0 for ctl AUDIO_REF_EC_UL1 MUX`), leaving the Qualcomm DSP Fluence AEC stub (`libqcomvoiceprocessing.so`) without a speaker reference signal.
- Dual-mic speaker paths (`speaker-mic` / `speaker-dmic-endfire` / `dmic-endfire`) open both mics (~14.3 cm apart) in stereo `L/R`, and boosting `Mono ADC Left/Right Capture Volume` from `47` to `57` increases speaker bleed.

## Fix

This module overlays two files under `/vendor/etc/` (with a `post-fs-data.sh` bind-mount fallback using `u:object_r:vendor_configs_file:s0` SELinux context so it works on KernelSU / ReSukiSU setups even without a metamodule):

1. `/vendor/etc/mixer_paths.xml` — adds the missing QCOM HAL input `<path>` definitions and routes `speaker-mic`, `speaker-dmic-endfire`, `dmic-endfire`, `voice-mic`, `voice-dmic-ef`, `voice-speaker-mic`, and `voice-speaker-dmic-ef` to mono `handset-mic` (`L/L`) at stock gain (`47`).
2. `/vendor/etc/audio_effects.xml` — switches `voice_communication` `aec` and `ns` from the broken QCOM DSP Fluence stub (`libqcomvoiceprocessing.so`) to AOSP's WebRTC software AEC3/NS (`libaudiopreprocessing.so`).

## Build & Install

```bash
python build.py
```

Flash `gta2xlwifi-voip-mic-fix.zip` in **KernelSU / ReSukiSU / APatch / Magisk**, or via ADB:

```bash
adb push gta2xlwifi-voip-mic-fix.zip /data/local/tmp/
adb shell su -c "ksud module install /data/local/tmp/gta2xlwifi-voip-mic-fix.zip"
adb reboot
```

## License

This project is licensed under the [MIT License](LICENSE).
