---
title: Audio Engineering & FAQ
layout: default
nav_order: 2
permalink: /architecture/
description: "Lab-verified bit-perfect 24-bit / 48 kHz ALSA USB capture (0 of 1,728,000 samples differ, 0.00 ppm HDMI clock lock), 96 kHz anti-alias sweep data, 0 dBFS gain staging (Analog Devices MT-001), ITU-R BT.1359 lip-sync math, zero DRM issues, zero flash wear, and troubleshooting."
---

# Audio Engineering, Sync & FAQ
{: .no_toc }

## On This Page
{: .no_toc .text-delta }

1. TOC
{:toc}

---

## Lab-Verified Bit-Perfect 24-bit / 48 kHz Capture & Sweep Data

Independent measurements in [`shanewastaken/lgtv_research`](https://github.com/shanewastaken/lgtv_research) ([`o26` findings](https://github.com/shanewastaken/lgtv_research#lg-c6-o26-findings)) tested `hw:0,13` on a 2026 LG OLED42C6PUA (`o26` / `lg115x`, webOS 26, Linux kernel `6.12.44`) over HDMI using two open-source Python analyzers.

Using [`analyze_bitperfect.py`](https://github.com/shanewastaken/lgtv_research/blob/main/tools/analyze_bitperfect.py), an 18.00-second 24-bit / 48 kHz signal containing silence, `-20 dBFS` noise, L 1 kHz and R 3 kHz channel checks, `-100 dBFS` tones, a `±1 LSB` square wave, `-1 dBFS` tones, and dense `-1 dBFS` noise produced **0 differing samples out of 1,728,000** (`max|diff| = 0`, gain `0.0000 dB`). The bottom 8 bits of `S32_LE` stayed strictly zero (true 24-bit MSB-justified PCM), and sync chirps 15.5 seconds apart measured **`0.00 ppm` drift**, showing the TV's internal capture clock locks directly to the HDMI source.

Then [`analyze_sweep.py`](https://github.com/shanewastaken/lgtv_research/blob/main/tools/analyze_sweep.py) ran a 20 Hz to 47 kHz log sine sweep at 96 kHz over HDMI. It showed a proper anti-alias filter on 96 kHz HDMI inputs (relaxed slightly near 24 kHz, with aliases rejected by **more than 105 dB down from 35 kHz up**). The TV's internal pipeline operates natively at **48 kHz** (ALSA accepts 8 to 384 kHz, though captures above 48 kHz just upsample), so capturing at `48000` Hz matches the true internal rate cleanly.

DRM does not block this path. Because `hw:0,13` sits post-decode on the TV's final mix, captures taken across `Sound Out = TV Speaker`, `TV volume = 0`, `TV muted`, and `Sound Out = Optical` stayed bit-identical in all four states, while Widevine/PlayReady DRM apps (Netflix, Prime Video, Hotstar) and HDCP HDMI inputs (PS5, Mac) play normally.

Exact bit depth depends on the TV's SoC. LG OLED `o26` exposes a lab-verified bit-perfect 24-bit bus (with Sound Mode on Standard and TV DSP off). Direct bit inspection of `192,000` `S32_LE` samples on Realtek `k8lpn` measured `0` non-zero bits below bit 16 (native 16-bit / 48 kHz bus), and the 2021 LG OLED C1 `o20n` exposes `S16_LE` via `hw:0,12`.

If your TV captures 16-bit uncompressed raw PCM rather than 24-bit bit-perfect, you do not lose practical listening quality. To human ears on speakers (and almost all headphones), uncompressed 16-bit / 48 kHz raw PCM (96 dB dynamic range) and 24-bit bit-perfect sound virtually identical in a living room. The clear audible jump comes from dropping lossy Bluetooth SBC or AAC compression for direct uncompressed USB LPCM.

## Fixed 0 dBFS Line-Level Output & Gain Staging

People often ask why the TV remote does not control the USB DAC's volume here. In Hi-Fi and studio monitoring rigs, keeping the digital feed fixed at full scale is standard gain staging, with no button-remapping scripts needed.

On a 16-bit PCM path, heavy software volume attenuation cuts into dynamic range by roughly **6.02 dB per bit** before the signal reaches your DAC, following the quantization SNR formula (`SNR = 6.02N + 1.76 dB`) documented in [Analog Devices MT-001](https://www.analog.com/media/en/training-seminars/tutorials/MT-001.pdf). Pulling software volume way down at night pushes quiet dialogue closer to the quantization noise floor.

Tapping `hw:0,13` (or `hw:0,12` on `o20n`) before the TV's volume stage feeds your external DAC or amplifier an unattenuated **fixed 0 dBFS (100%) digital line-level LPCM signal** at 48 kHz. Your external amp, active speaker knob, or DAC hardware volume stage handles listening level cleanly while preserving full SNR. Routing through ALSA [`plughw:`](https://www.alsa-project.org/alsa-doc/alsa-lib/pcm_plugins.html) passes audio through untouched when capture and DAC formats match (exact 48 kHz integer rate match, no resampling) while handling `S16_LE`, `S24_3LE`, and `S32_LE` conversion automatically across UAC1 and UAC2 hardware, avoiding the silent-DAC bug seen on `S16_LE`-hardcoded system mixers.

## Lip-Sync Math & Zero-Echo Dual Speakers

At 48 kHz, `--buffer-size=2048` holds **42.67 ms per side**. Accounting for `aplay`'s default full-buffer start threshold, capture period buffering, and USB/DAC overhead puts total steady-state pipe delay around **55 to 90 ms**. Under **[Recommendation ITU-R BT.1359-1](https://www.itu.int/rec/R-REC-BT.1359/en)** (the ITU broadcast standard for sound and picture timing), human viewers do not detect audio lagging picture until roughly **125 ms** (`-125 ms` detectability, `-185 ms` acceptability), keeping `--buffer-size=2048` comfortably inside the undetectable lip-sync window for movies, streaming apps, and PS5 HDMI gameplay.

Simultaneous speakers are a separate acoustic constraint: two speakers playing 55 to 90 ms apart normally trigger audible echo (the Haas / precedence effect). Here, `hw:0,13` and `hw:0,12` tap audio **before** the TV's internal speaker DSP delay, which roughly cancels the ALSA pipe delay. Across independently tested hardware (Realtek `k8lpn` on webOS 25, LG OLED C6 `o26` on webOS 26, and a 2021 LG OLED55C1PSA `o20n` on webOS 6.5.3 with an iFi ZEN Air DAC 2, [verified here](https://www.reddit.com/r/webos/s/HtLsc9rHbN)), `--buffer-size=2048` aligned closely enough with the built-in speakers for **zero audible echo when both TV speakers and external speakers play at full listening volumes**. Switching to Game Optimizer or Low Latency modes can reduce internal TV DSP delay and shift that alignment. If any TV model or picture mode introduces echo, holding Volume Down to `0` on the LG remote takes one second and leaves no mute icon.

## Why `-t raw`, Zero Flash Wear & Zero System Config Edits

Passing `-t raw` explicitly on both `arecord` and `aplay` fixes a hard ALSA ceiling. In upstream [`alsa-utils` (`aplay/aplay.c`)](https://github.com/alsa-project/alsa-utils/blob/master/aplay/aplay.c), standard WAV capture caps at `2147483648LL` bytes (2 GiB, about 3 hours and 6 minutes at 16-bit 48 kHz stereo), forcing a brief restart mid-session. Raw mode raises that cap to `LLONG_MAX`, so playback runs nonstop.

Meanwhile, LG's internal [`com.webos.service.config`](https://www.webosose.org/docs/reference/ls2-api/com-webos-service-config/) service handles product-specific hardware settings (documented by webOS Open Source Edition for factory test configuration), and LG's [`com.webos.service.audio`](https://www.webosose.org/docs/reference/ls2-api/com-webos-service-audio/) Sound Out layer routes USB audio exclusively to one output while disabling LG sound modes and EQ (only available on newer webOS 22+ branches).

Keeping everything inside two isolated POSIX scripts (`/home/root/auto-dac.sh` and `/var/lib/webosbrew/init.d/99-autodac`) avoids those limits across webOS generations. Nothing touches `com.webos.service.config`, `audiod`, or read-only firmware partitions, so OS updates have no modified config keys to conflict with.

Runtime footprint stays minimal with zero flash wear. When no USB DAC is plugged in, `arecord` and `aplay` do not run and the loop sleeps (`sleep 3`) at **~0.12 MB RAM and `0.0%` CPU**. While a DAC is connected, the loop blocks synchronously on the pipe with zero polling wakeups, using **~1.8 MB RAM** out of 1.5 GB+ (~0.1%). Only ~1 KB sits on disk for the two scripts, while live audio moves strictly through two 8 KB ALSA ring buffers (16 KB each for `S32_LE`) and an in-RAM kernel pipe with zero ongoing disk writes. `99-autodac` follows [`webosbrew`](https://github.com/webosbrew/webos-homebrew-channel)'s non-blocking `init.d` rule by launching `/home/root/auto-dac.sh` in the background and exiting `0` immediately, using `/proc` PID matching and `killall -9` so restarts and uninstall work cleanly across webOS 6 through 26 (and Homebrew Channel `v0.8.0+` supports boot autostart on webOS `< 4.0`).

---

## Troubleshooting

### Checking active kernel stream parameters
Run `(ps -ef 2>/dev/null || ps) | grep -E "arecord|aplay|auto-dac" | grep -v grep` in SSH to confirm 1 `auto-dac.sh`, 1 `arecord`, and 1 `aplay` process while plugged in. To inspect live negotiated kernel formats and sample rate (`48000 Hz`), read `/proc/asound/card0/pcm*c/sub0/hw_params` and `/proc/asound/card*/stream0`.

### Applying edits to `auto-dac.conf` or `auto-dac.sh`
After changing any setting, always run `/var/lib/webosbrew/init.d/99-autodac` (or reboot the TV) so the new config loads.

### Manual test prints `Killed` or `Aborted by signal Terminated...` right after starting
An old `auto-dac.sh` is running in the background and interrupting your test. Run the `/proc` + `killall -9` [Uninstall](/webos-usb-dac-audio/#uninstall) command first, then re-run [Step 2](/webos-usb-dac-audio/#step-2).

### No sound after waking from Quick Start+ standby
Unplug the USB DAC for 4 seconds and plug it back in so the loop restarts cleanly. Turning **Quick Start+** off in TV Settings prevents standby resume glitches. After a cold boot, wait ~30 to 60 seconds before powering off again so startup scripts finish and Homebrew Channel clears its failsafe flag.

### Audio pops, USB-to-Optical subdevices, and studio interface power
If you hear pops or see `underrun!!!`, bump `BUFFER_SIZE="4096"` in `/var/lib/webosbrew/auto-dac.conf` and restart `99-autodac`. If a USB-to-Optical combo adapter lists Optical as `device 1` in `aplay -l`, set `DAC_DEV="1"` in `auto-dac.conf`. For power-hungry studio interfaces or bus-powered desktop DACs (like the iFi ZEN Air DAC 2 at up to ~3.55W), [LG rates TV USB 2.0 ports at 5V / 500mA maximum](https://www.lg.com/us/support/help-library/lg-tv-troubleshooting-a-usb-device-not-recognized--20153139045698), so connect through an AC-powered USB hub (or an external DC power brick if your device has one).

### Headphones on a buttonless USB dongle
Check `amixer -c <CardID> scontrols` before putting sensitive IEMs on. Keep in mind USB hardware mixer levels reset on unplug or reboot unless you apply `amixer` inside `auto-dac.sh` before `arecord`.
