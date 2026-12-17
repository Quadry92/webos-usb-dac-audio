# webos-usb-dac-audio

![Platform](https://img.shields.io/badge/platform-LG%20webOS%20%28Rooted%29-crimson)
![Tested](https://img.shields.io/badge/tested-webOS%206%20to%2026%20%28k8lpn%20%7C%20o20n%20%7C%20o26%29-blue)
![Audio](https://img.shields.io/badge/audio-Up%20to%20Bit--Perfect%2024--bit%20PCM-orange)
![License](https://img.shields.io/badge/license-MIT-green)

Send direct, uncompressed stereo LPCM audio (up to bit-perfect 24 bit / 48 kHz lossless) from a rooted LG webOS TV through a USB DAC to external 3.5mm AUX speakers, built for zero config edits and automatic plug in and plug out daily watching.
Works with other class compliant USB audio devices too.

[Highlights](#highlights) · [Tested TVs](#what-was-actually-tested-and-what-was-not) · [Setup Guide](#step-by-step-setup) · [Auto Start Scripts](#step-3-make-it-automatic-no-terminal-needed) · [Troubleshooting](#troubleshooting) · [Uninstall](#uninstall) · [Credits](#credits)

---

## Table of Contents

* [Highlights](#highlights)
* [Why I Made This](#why-i-made-this)
* [What Was Actually Tested (And What Was Not)](#what-was-actually-tested-and-what-was-not)
* [What You Need](#what-you-need)
* [Step by Step Setup](#step-by-step-setup)
  * [Step 1: Check Your TV First (Takes 30 Seconds)](#step-1-check-your-tv-first-takes-30-seconds)
  * [Step 2: Test Live Sound and Buffer Size](#step-2-test-live-sound-and-buffer-size)
  * [Step 3: Make It Automatic (No Terminal Needed)](#step-3-make-it-automatic-no-terminal-needed)
    * [Option 1: 16 bit WAV (Legacy, Realtek and LX Semicon)](#option-1-16-bit-wav-legacy-realtek-and-lx-semicon)
    * [Option 2: Raw PCM Mode (Full Auto 16 bit and 24 bit, Recommended)](#option-2-raw-pcm-mode-full-auto-16-bit-and-24-bit-recommended)
* [Does This Affect TV Storage or RAM?](#does-this-affect-tv-storage-or-ram)
* [Troubleshooting](#troubleshooting)
* [Uninstall](#uninstall)
* [Credits](#credits)

<details>
<summary><strong>Quick Start Summary (Click to expand)</strong></summary>

1. Open [webOS Dev Manager](https://github.com/webosbrew/dev-manager-desktop), select your [rooted TV](https://tv.slada.sk/guides/rooting-guide), and open the **Terminal** tab.
2. Plug in your USB DAC, start with your external amp knob or DAC volume turned down low, and run [Step 1](#step-1-check-your-tv-first-takes-30-seconds) to confirm your TV detects your USB DAC.
3. Run [Step 2](#step-2-test-live-sound-and-buffer-size) to verify live sound in RAM (auto-detects your DAC, `hw:0,13` or `hw:0,12`, and `S32_LE` or `S16_LE`).
4. Paste [Option 2](#option-2-raw-pcm-mode-full-auto-16-bit-and-24-bit-recommended) in [Step 3](#step-3-make-it-automatic-no-terminal-needed) once and press Enter.
5. Audio starts within 3 seconds, then close the Terminal for good. For daily watching, just plug in your USB DAC to start audio and unplug it to stop.

</details>

---

## Highlights

**100% Bit-Perfect 24 bit / 48 kHz Lossless PCM on selected TVs.** Exact bit depth depends completely on your TV's SoC, and lab verification ([`analyze_bitperfect.py`](https://github.com/shanewastaken/lgtv_research/blob/main/tools/analyze_bitperfect.py)) confirmed bit-perfect 24 bit / 48 kHz capture (`0` of `1,728,000` samples differ, `0.00 ppm` HDMI clock lock, with TV sound effects off).

It runs straight on Linux kernel ALSA (`snd-usb-audio`) so it does not depend on a specific webOS version or UI flag (physically confirmed from webOS 6 through webOS 26). Once you paste [Step 3](#step-3-make-it-automatic-no-terminal-needed), you never open SSH again. Plug in your USB DAC and sound starts within 3 seconds, unplug it and playback stops with `0.0%` CPU, turn the TV off and on and it resumes on boot. Zero webOS system config edits and zero TV menu switching.

Plays cleanly across DRM streaming apps (Prime Video, Netflix, Hotstar) and HDCP HDMI inputs (PS5, Mac) in uncompressed stereo PCM. Your TV's built in speakers stay active alongside external USB speakers at full normal or loud volume with zero echo or perceptible lip-sync delay on tested setups (comfortably under [ITU-R BT.1359-1](https://www.itu.int/rec/R-REC-BT.1359/en)'s `-125 ms` broadcast detectability limit), or simply hold Volume Down to `0` on your LG remote in 1 second if you only want external sound (no mute icon). Works with UAC1 and UAC2 USB DACs, USB to Optical converters, and class compliant studio interfaces, while using ~1.8 MB RAM active (~0.12 MB and `0.0%` CPU idle), causing zero flash or hardware wear, and rolling back 100% to stock [in one line](#uninstall).

---

## Why I Made This

First published publicly on **November 17, 2026**. Many newer LG TVs do not have a 3.5mm AUX port anymore, leaving only Optical, HDMI ARC, and Bluetooth. If you already own wired AUX speakers without an Optical port (or with an older Bluetooth chip that makes audio sound flat), you cannot plug them straight into the TV. And if you plug a USB DAC into the TV's USB port, webOS ignores it in the Sound Settings menu.

But LG left the `snd-usb-audio` driver compiled inside the TV's Linux kernel on many models.

By reading the TV's internal ALSA audio stream with `arecord` and sending it straight to `aplay` on the USB DAC, you get uncompressed 48 kHz stereo LPCM audio directly from the USB port to your 3.5mm AUX speakers, across DRM streaming apps (tested on Prime Video, Netflix, and Hotstar) and HDMI inputs (tested on PS5 and Mac).

Using a `2048` buffer size keeps the sound matched with the TV's internal speakers so there is zero audible echo or delay on tested setups, and you do not need to touch any TV sound settings or menus. Both the TV speakers and your external speakers can play together at full normal or loud listening volumes (the TV speakers do not need to be kept low), creating a wider, more immersive soundstage where the TV anchors dialogue at screen height while your external speakers widen stereo separation and add cleaner low end extension. Each keeps its own volume control (TV remote for TV speakers, external knob or remote for AUX speakers).

> [!WARNING]
> `hw:0,13` (and `hw:0,12` where used) captures audio **before** the TV's volume control, sending a fixed 0 dBFS (100%) digital line level signal to your USB DAC with TV volume at `0` or muted. Because that USB output is unattenuated 100% digital level, always start with your **external amp knob or DAC volume** low when first plugging in (your TV speakers can stay at any normal or loud volume). If you use sensitive headphones or IEMs on a USB dongle DAC that has no physical volume buttons, do not put them on right away. Check if your DAC has a hardware mixer (`amixer -c <CardID> scontrols`) that you can lower with `amixer` (USB DAC mixer levels reset on unplug or reboot unless you apply `amixer` inside `auto-dac.sh` before `arecord`), otherwise it will play locked at 100%.

```text
[ TV Internal Audio (hw:0,13 / hw:0,12) ] ──(48kHz Stereo LPCM)──> [ USB DAC (snd-usb-audio) ] ──> [ 3.5mm AUX / Optical / Studio Monitors ]
```

---

## What Was Actually Tested (And What Was Not)

| TV Model | SoC / OS | Capture Tap & Format | USB DAC & Verified Notes | Tested By |
| :--- | :--- | :--- | :--- | :--- |
| **LG 43UR8050PSB** (43" UHD) | Realtek `k8lpn`, `webOS 25` (`10.3.1-3001`, Rooted) | `hw:0,13` (`MARS CAPTURE_TEST`), `S16_LE` & `S32_LE` 48 kHz, `-t raw` | **Audiocular Aura** → Mitashi TWR-8480, Prime Video, Netflix, Hotstar, zero echo | `@Quadry92` |
| **LG OLED55C1PSA** (55" OLED C1) | LX/Alpha `o20n` (`lg115x`), `webOS 6` (`6.5.3-47`, Rooted) | `hw:0,12` (`Capture for dsnoop`), `S16_LE` 48 kHz, `-t raw` | **iFi ZEN Air DAC 2**, [zero echo and zero delay confirmed](https://www.reddit.com/r/webos/s/HtLsc9rHbN) | Guided setup (Reddit user hardware test) |
| **LG OLED42C6PUA** (42" OLED C6) | LX/Alpha `o26` (`lg115x`), `webOS 26` (`11.2.0`, Linux `6.12.44`, Rooted) | `hw:0,13` (unnamed mix), **bit-perfect** 24 bit (`S32_LE`) 48 kHz, `-t raw` | **Fosi Audio DS2**, HDMI PS5 & Mac audio | [`@shanewastaken` (#2)](https://github.com/Quadry92/webos-usb-dac-audio/issues/2) |

Because this works directly on Linux kernel ALSA (`snd-usb-audio`), it does not rely on a specific webOS version or Sound Out UI flag. Physically confirmed across webOS 6 (`o20n`), webOS 25 (`k8lpn`), and webOS 26 (`o26`), and expected to work on other rooted webOS versions (like webOS 4, 5, 22, 23, and 24) wherever the TV kernel includes `snd-usb-audio`, an ALSA capture tap, and working `webosbrew` `init.d` startup.

Other rooted Realtek LG TVs (`k6hp`, `k7lp`, `k8lp`, `k8hp`, `k8hpp`, check your chip on [throwaway96/webos-kernel-drivers](https://github.com/throwaway96/webos-kernel-drivers)), other LX Semicon / Alpha OLED chips (`O18`, `O20`, `O22`, `O24`, `M16P`, `M23`), and standard plug and play USB DACs, USB to Optical converters, or class compliant studio interfaces are expected to work as well. MStar (`LM18A`, `LM21A`), MediaTek (`A5LR`), and older webOS 1 to 5 builds are untested so far (note that webOS builds below `4.0` require Homebrew Channel `v0.8.0+` for boot autostart, since earlier HBC builds had boot-hook limitations in [Issue #124](https://github.com/webosbrew/webos-homebrew-channel/issues/124) and [Issue #267](https://github.com/webosbrew/webos-homebrew-channel/issues/267)), so use [Step 1](#step-1-check-your-tv-first-takes-30-seconds) to check in 30 seconds without wasting time.

Keep capture at `48000` Hz. Log sine sweep measurements ([`analyze_sweep.py`](https://github.com/shanewastaken/lgtv_research/blob/main/tools/analyze_sweep.py), [`o26` findings](https://github.com/shanewastaken/lgtv_research#lg-c6-o26-findings)) confirmed a proper anti-alias filter on 96 kHz HDMI inputs (a bit relaxed near 24 kHz, with aliases more than `105 dB` down from 35 kHz up) and a native 48 kHz internal pipeline (capturing above 48 kHz only upsamples).

<details>
<summary><strong>16 bit vs. 24 bit Bit-Perfect: Does It Actually Matter? (Plus 3-Second SoC Bit Check)</strong></summary>

Whether your TV captures true 24 bit or 16 bit depends completely on its SoC. For example, LG OLED `o26` exposes a lab-verified bit-perfect 24 bit bus, while direct bit inspection on Realtek `k8lpn` (`0` of `192,000` `S32_LE` samples non-zero below bit 16, though `S32_LE` plays cleanly) and LG OLED `o20n` (`hw:0,12`, `S16_LE`) confirmed 16 bit / 48 kHz output.

If your TV's SoC only gives 16 bit uncompressed raw PCM instead of 24 bit bit-perfect, do not stress over it. To human ears on speakers (and almost all headphones), uncompressed 16 bit / 48 kHz raw PCM (96 dB dynamic range) and 24 bit bit-perfect sound virtually identical. In a real living room, the difference is strictly on paper, human brain psychology, and audiophile peace of mind.

Where you **will** definitely hear a clear difference right away is dropping lossy wireless compression like Bluetooth SBC or AAC for direct uncompressed USB LPCM, which both 16 bit and 24 bit deliver cleanly.

**Check if your TV's SoC has a true 24 bit bus (requires `node`, built into webOS 5+, takes 3 seconds in SSH while any video plays):**
```bash
if ! command -v node >/dev/null 2>&1; then
  echo "node not found (webOS 5+ required)"
else
  for p in /proc/[0-9]*; do pid="${p#/proc/}"; [ "$pid" = "$$" ] && continue; [ -r "$p/cmdline" ] || continue; { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh' && kill "$pid" 2>/dev/null; done; killall -9 arecord aplay >/dev/null 2>&1; sleep 1
  CAP=""; T=""; timeout -s KILL 1 true 2>/dev/null && T="timeout -s KILL 5" || { timeout -s KILL -t 1 true 2>/dev/null && T="timeout -s KILL -t 5"; }; DEVS=""; [ -c /dev/snd/pcmC0D13c ] && DEVS="hw:0,13"; [ -c /dev/snd/pcmC0D12c ] && arecord -l 2>/dev/null | grep -qi "card 0:.*device 12:.*dsnoop" && DEVS="${DEVS:+${DEVS} }hw:0,12"
  if [ -z "$DEVS" ]; then
    echo "No hw:0,13 or dsnoop hw:0,12 capture tap found"
  else
    for d in $DEVS; do $T arecord -q -D "$d" -t raw -f S32_LE -r 48000 -c 2 -d 1 >/dev/null 2>&1 && { CAP="$d"; break; }; done
    if [ -n "$CAP" ]; then
      arecord -q -D "$CAP" -t raw -f S32_LE -r 48000 -c 2 -d 2 | node -e 'const fs=require("fs"),b=fs.readFileSync(0);let t=0,top=0,b24=0,b0=0;for(let i=0;i+4<=b.length;i+=4){const v=b.readInt32LE(i);t++;if(v&0xFFFF0000)top++;if(v&0xFF00)b24++;if(v&0xFF)b0++;}console.log({tap:process.argv[1],samples:t,top16:top,true24bit:b24,bottom8:b0});if(!top)console.log("Warning: captured silence - play a video and retry.");' "$CAP"
    else
      echo "Tap is S16_LE only (no S32_LE bus)"
    fi
  fi
  [ -x /var/lib/webosbrew/init.d/99-autodac ] && /var/lib/webosbrew/init.d/99-autodac
fi
```
`true24bit: 0` means a native 16 bit bus (`S16_LE` uses half the pipe bandwidth with identical audio). High `true24bit` with `bottom8: 0` means a true 24 bit bus (`S32_LE` carries all 24 bits).

</details>

---

## What You Need

1. [A rooted LG webOS TV](https://tv.slada.sk/guides/rooting-guide) with [webOS Homebrew Channel (`webosbrew`)](https://github.com/webosbrew/webos-homebrew-channel) installed and Root SSH enabled.
2. [webOS Dev Manager](https://github.com/webosbrew/dev-manager-desktop) (on PC or Android) or any SSH app (such as Termius or PuTTY).
3. A USB DAC (or USB to 3.5mm audio adapter) and external 3.5mm AUX speakers or headphones.

---

## Step by Step Setup

### Step 1: Check Your TV First (Takes 30 Seconds)
Plug your USB DAC into the TV's USB port, start with your external amp knob or DAC volume turned down low, and run these read only commands in your SSH terminal (the first line prints your TV's exact chip name, such as `k8lpn`, `o20n`, or `o26`):

```bash
nyx-cmd DeviceInfo query device_name
cat /proc/asound/cards
aplay -l
arecord -l
```

#### 1. Check `cat /proc/asound/cards` and `aplay -l` for your USB DAC:
If your USB DAC shows up, your TV kernel supports USB audio. [Step 2](#step-2-test-live-sound-and-buffer-size) and [Step 3](#step-3-make-it-automatic-no-terminal-needed) detect your USB DAC, capture tap (`hw:0,13` or `hw:0,12`), and format (`S32_LE` or `S16_LE`) automatically. You only need the **Card ID** inside `[ ]` from `cat /proc/asound/cards` (without trailing spaces, and do **not** copy `[ ]` from `aplay -l`, where the Card ID is before `[ ]`) if you plug in multiple USB audio devices at once or check `amixer`.
```text
2 [AudiocularAura ]: USB-Audio - Audiocular-Aura
                     TTGK Technology Audiocular-Aura at usb-18050000.xhci_top-1, high speed
```
If your USB DAC does NOT show up at all, stop here so you do not waste your time. Your TV model's kernel was compiled without `snd-usb-audio`. Look at [nickvsnetworking/webos-audiostream-remote](https://github.com/nickvsnetworking/webos-audiostream-remote) instead, which streams `hw:0,13` over Wi-Fi to a phone or PC where you can plug in your DAC.

#### 2. Check `arecord -l` for your TV's internal audio capture device (`hw:X,Y`):
In `arecord -l`, `card X, device Y` becomes `hw:X,Y`:
```text
card 0: Mars [Mars], device 12: MARS DSNOOP [MARS DSNOOP]
card 0: Mars [Mars], device 13: MARS CAPTURE_TEST [MARS CAPTURE_TEST]
```
Automatic detection covers both `hw:0,13` (used by most Realtek and newer LX Semicon TVs) and `hw:0,12` (`dsnoop`, used when `hw:0,13` is missing or returns `Input/output error`).

On untested TVs with other unnamed capture nodes (`hw:0,10` through `hw:0,15`), if neither `hw:0,13` nor `hw:0,12` produces audio, run this read only scan loop while a video is playing to find active taps (auto-detects BusyBox `timeout` syntax, adjust the list to match your `arecord -l`, and **skip any `Mic`, `FARFIELD`, `WoV`, `PDM`, or `Feedback` entries** because opening unknown mic or feedback nodes can crash a TV):
```bash
T=""
timeout -s KILL 1 true 2>/dev/null && T="timeout -s KILL 5" || { timeout -s KILL -t 1 true 2>/dev/null && T="timeout -s KILL -t 5"; }
for d in 0,10 0,11 0,12 0,13 0,14 0,15; do
  n=$($T arecord -q -D plughw:$d -f S16_LE -r 48000 -c 2 -d 3 -t raw 2>/dev/null | tr -d '\000' | wc -c)
  echo "plughw:$d -> $n non-zero bytes"
done
```
*(Non-zero bytes just means the tap is active, and some taps carry raw static, so test any non-zero device in [Step 2](#step-2-test-live-sound-and-buffer-size). For safely surveying untested LG models without opening audio devices first, check `scripts/survey.sh` in [`shanewastaken/lgtv_research`](https://github.com/shanewastaken/lgtv_research). webOS also runs PulseAudio, which can be checked with `pactl list short sources`, though hardware decoded movies and HDMI audio on OLED TVs typically bypass PulseAudio).*

---

### Step 2: Test Live Sound and Buffer Size
Start with your external amp knob or DAC volume turned down low, verify your DAC is powered on, play any video or music on your TV, and paste this single self-detecting test block (stops any old daemon, detects your USB DAC, checks `hw:0,13` then `dsnoop` `hw:0,12`, picks `S32_LE` or `S16_LE`, and starts live nonstop raw PCM at `--buffer-size=2048`):

```bash
for p in /proc/[0-9]*; do pid="${p#/proc/}"; [ "$pid" = "$$" ] && continue; [ -r "$p/cmdline" ] || continue; { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh' && kill "$pid" 2>/dev/null; done; killall -9 arecord aplay >/dev/null 2>&1; sleep 1
T=""; timeout -s KILL 1 true 2>/dev/null && T="timeout -s KILL 5" || { timeout -s KILL -t 1 true 2>/dev/null && T="timeout -s KILL -t 5"; }
CARD=""; for c in /proc/asound/card*; do [ -f "$c/usbid" ] || continue; n="${c#/proc/asound/card}"; [ -c "/dev/snd/pcmC${n}D0p" ] && { CARD="$n"; break; }; done
DEVS=""; [ -c /dev/snd/pcmC0D13c ] && DEVS="hw:0,13"; [ -c /dev/snd/pcmC0D12c ] && arecord -l 2>/dev/null | grep -qi "card 0:.*device 12:.*dsnoop" && DEVS="${DEVS:+${DEVS} }hw:0,12"
CAP=""; FMT=""; for d in $DEVS; do for f in S32_LE S16_LE; do $T arecord -q -D "$d" -t raw -f "$f" -r 48000 -c 2 --buffer-size=2048 -d 1 >/dev/null 2>&1 && { CAP="$d"; FMT="$f"; break 2; }; done; done
echo "Detected -> DAC card: ${CARD:-NOT FOUND} | Tap: ${CAP:-NOT FOUND} | Format: ${FMT:-NOT FOUND}"
[ -n "$CARD" ] && [ -n "$CAP" ] && arecord -D "$CAP" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},0" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048
```

Slowly turn up your external amp or DAC knob. Once you hear clean sound, press **`Ctrl+C`** to stop the manual test and move straight to **[Step 3](#step-3-make-it-automatic-no-terminal-needed)**.

<details>
<summary><strong>Only if Step 2 printed an error or you need a custom override (Click to expand)</strong></summary>

* If you see `underrun!!!` lines or hear audio pops, change `2048` to `4096` in both places above (on tested TVs, `2048` = ~42.7 ms per side / ~43 to 85 ms total played cleanly with zero echo or delay).
* If you see `Killed` or `Aborted by signal Terminated...` right after starting, clear any old background daemon using [Uninstall](#uninstall) and re-run [Step 2](#step-2-test-live-sound-and-buffer-size).
* For a custom tap, format, or subdevice on an untested TV (for example `plughw:0,13` if `hw:` gives a format error, `S16_LE` only, or `DEV="1"` for a USB to Optical adapter on device 1), set `CARD`, `CAP`, `FMT`, and `DEV` directly using your numbers from [Step 1](#step-1-check-your-tv-first-takes-30-seconds):
  ```bash
  CARD="2"; CAP="hw:0,13"; FMT="S16_LE"; DEV="0"
  arecord -D "$CAP" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},${DEV}" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048
  ```

</details>

---

### Step 3: Make It Automatic (No Terminal Needed)

Pick **one** of the two options below and paste it once into your terminal. Once installed, you never open SSH again: plugging in your USB DAC starts sound within 3 seconds, unplugging stops it cleanly, and turning the TV off and on resumes automatically.

> [!IMPORTANT]
> **[Option 2](#option-2-raw-pcm-mode-full-auto-16-bit-and-24-bit-recommended) (Recommended)** auto-detects your USB DAC (`DAC_ID="auto"`), capture tap (`CAPTURE_DEV="auto"` → `hw:0,13` or `dsnoop` `hw:0,12`), and format (`FORMAT="auto"` → `S32_LE` or `S16_LE`), so most users can paste it with **zero edits** (use [Option 1](#option-1-16-bit-wav-legacy-realtek-and-lx-semicon) only if you specifically want legacy WAV mode).

#### Option 1: 16 bit WAV (Legacy, Realtek and LX Semicon)
*Standard WAV mode (`STREAM_TYPE="wav"`, `FORMAT="S16_LE"`). Hits ALSA's 2 GiB WAV limit after 3 hours 6 minutes, pauses for ~4 seconds, and restarts automatically.*

```bash
for p in /proc/[0-9]*; do pid="${p#/proc/}"; [ "$pid" = "$$" ] && continue; [ -r "$p/cmdline" ] || continue; { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh' && kill "$pid" 2>/dev/null; done
killall -9 arecord aplay >/dev/null 2>&1
sleep 1
mkdir -p /var/lib/webosbrew/init.d

cat << 'EOF' > /home/root/auto-dac.sh
#!/bin/sh
trap '' HUP

DAC_ID="auto"
DAC_DEV="0"
CAPTURE_DEV="auto"
BUFFER_SIZE="2048"
FORMAT="S16_LE"
STREAM_TYPE="wav"

CONF="/var/lib/webosbrew/auto-dac.conf"
[ -f "${CONF}" ] && [ -r "${CONF}" ] && . "${CONF}"

trim() { printf '%s' "$1" | tr -d ' \t\r\n'; }
DAC_ID=$(trim "${DAC_ID}")
DAC_DEV=$(trim "${DAC_DEV}")
CAPTURE_DEV=$(trim "${CAPTURE_DEV}")
BUFFER_SIZE=$(trim "${BUFFER_SIZE}")
FORMAT=$(trim "${FORMAT}")
STREAM_TYPE=$(trim "${STREAM_TYPE}")

[ -n "${DAC_DEV}" ] || DAC_DEV="0"
[ -n "${BUFFER_SIZE}" ] || BUFFER_SIZE="2048"
case "${STREAM_TYPE}" in
  wav|WAV|Wav) STREAM_TYPE="wav" ;;
  *)           STREAM_TYPE="raw" ;;
esac

TIMEOUT_CMD=""
timeout -s KILL 1 true 2>/dev/null && TIMEOUT_CMD="timeout -s KILL 5" || {
  timeout -s KILL -t 1 true 2>/dev/null && TIMEOUT_CMD="timeout -s KILL -t 5"
}

CACHED_CAP=""
CACHED_FMT=""

find_usb_card() {
  for c in /proc/asound/card*; do
    [ -f "${c}/usbid" ] || continue
    num="${c#/proc/asound/card}"
    [ -c "/dev/snd/pcmC${num}D${DAC_DEV}p" ] || continue
    TARGET_CARD="${num}"
    return 0
  done
  return 1
}

is_dac_present() {
  TARGET_CARD=""
  case "${DAC_ID}" in
    auto|AUTO|Auto) find_usb_card ;;
    "")             return 1 ;;
    *[!0-9]*)       if [ -L "/proc/asound/${DAC_ID}" ] && [ -f "/proc/asound/${DAC_ID}/id" ]; then
                      TARGET_CARD="${DAC_ID}"
                    else
                      case "${DAC_ID}" in
                        card[0-9]*)
                          num="${DAC_ID#card}"
                          case "${num}" in
                            *[!0-9]*|"") ;;
                            *) [ -f "/proc/asound/card${num}/id" ] && TARGET_CARD="${num}" ;;
                          esac ;;
                      esac
                    fi ;;
    *)              if [ -f "/proc/asound/card${DAC_ID}/id" ] || [ -f "/proc/asound/${DAC_ID}/id" ]; then
                      TARGET_CARD="${DAC_ID}"
                    fi ;;
  esac
  [ -n "${TARGET_CARD}" ]
}

resolve_capture() {
  [ -n "${CACHED_CAP}" ] && [ -n "${CACHED_FMT}" ] && return 0

  cap_auto=0
  case "${CAPTURE_DEV}" in
    auto|AUTO|Auto|"")
      cap_auto=1
      devs=""
      [ -c "/dev/snd/pcmC0D13c" ] && devs="hw:0,13"
      if [ -c "/dev/snd/pcmC0D12c" ] && arecord -l 2>/dev/null | grep -qi "card 0:.*device 12:.*dsnoop"; then
        devs="${devs:+${devs} }hw:0,12"
      fi
      [ -n "${devs}" ] || return 1
      ;;
    *) devs="${CAPTURE_DEV}" ;;
  esac

  fmt_auto=0
  case "${FORMAT}" in
    auto|AUTO|Auto|"")
      fmt_auto=1
      if [ "${STREAM_TYPE}" = "raw" ]; then
        fmts="S32_LE S16_LE"
      else
        fmts="S16_LE"
      fi
      ;;
    *) fmts="${FORMAT}" ;;
  esac

  if [ "${cap_auto}" = "0" ] && [ "${fmt_auto}" = "0" ]; then
    CACHED_CAP="${CAPTURE_DEV}"
    CACHED_FMT="${FORMAT}"
    return 0
  fi

  for dev in ${devs}; do
    for fmt in ${fmts}; do
      if ${TIMEOUT_CMD} arecord -q -D "${dev}" -t raw -f "${fmt}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" -d 1 >/dev/null 2>&1; then
        CACHED_CAP="${dev}"
        CACHED_FMT="${fmt}"
        return 0
      fi
    done
  done
  return 1
}

while true; do
  if is_dac_present; then
    killall -9 arecord aplay >/dev/null 2>&1
    if resolve_capture; then
      if [ "${STREAM_TYPE}" = "raw" ]; then
        arecord -q -D "${CACHED_CAP}" -t raw -f "${CACHED_FMT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
          { aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" -t raw -f "${CACHED_FMT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1; killall -9 arecord >/dev/null 2>&1; }
      else
        arecord -q -D "${CACHED_CAP}" -t wav -f "${CACHED_FMT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
          { aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1; killall -9 arecord >/dev/null 2>&1; }
      fi
      killall -9 arecord aplay >/dev/null 2>&1
      if is_dac_present || { [ "${CACHED_CAP}" = "hw:0,12" ] && [ -c "/dev/snd/pcmC0D13c" ]; }; then
        CACHED_CAP=""; CACHED_FMT=""
      fi
    fi
  fi
  sleep 3
done
EOF
chmod +x /home/root/auto-dac.sh

cat << 'EOF' > /var/lib/webosbrew/init.d/99-autodac
#!/bin/sh
trap '' HUP
killed=0
for p in /proc/[0-9]*; do
  pid="${p#/proc/}"
  [ "$pid" = "$$" ] && continue
  [ -r "$p/cmdline" ] || continue
  if { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh'; then
    kill "$pid" >/dev/null 2>&1 && killed=1
  fi
done
for p in arecord aplay; do
  killall -9 "$p" >/dev/null 2>&1 && killed=1
done
[ "$killed" = "1" ] && sleep 1
/home/root/auto-dac.sh </dev/null >/dev/null 2>&1 &
exit 0
EOF
chmod +x /var/lib/webosbrew/init.d/99-autodac

/var/lib/webosbrew/init.d/99-autodac
```

#### Option 2: Raw PCM Mode (Full Auto 16 bit and 24 bit, Recommended)
*Uses `-t raw` explicitly on both sides so it never hits the 2 GiB WAV restart limit and runs nonstop. Auto-detects your USB DAC, capture tap (`hw:0,13` or `dsnoop` `hw:0,12`), and highest supported bit format (`S32_LE` or `S16_LE`).*

```bash
for p in /proc/[0-9]*; do pid="${p#/proc/}"; [ "$pid" = "$$" ] && continue; [ -r "$p/cmdline" ] || continue; { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh' && kill "$pid" 2>/dev/null; done
killall -9 arecord aplay >/dev/null 2>&1
sleep 1
mkdir -p /var/lib/webosbrew/init.d

cat << 'EOF' > /home/root/auto-dac.sh
#!/bin/sh
trap '' HUP

DAC_ID="auto"
DAC_DEV="0"
CAPTURE_DEV="auto"
BUFFER_SIZE="2048"
FORMAT="auto"
STREAM_TYPE="raw"

CONF="/var/lib/webosbrew/auto-dac.conf"
[ -f "${CONF}" ] && [ -r "${CONF}" ] && . "${CONF}"

trim() { printf '%s' "$1" | tr -d ' \t\r\n'; }
DAC_ID=$(trim "${DAC_ID}")
DAC_DEV=$(trim "${DAC_DEV}")
CAPTURE_DEV=$(trim "${CAPTURE_DEV}")
BUFFER_SIZE=$(trim "${BUFFER_SIZE}")
FORMAT=$(trim "${FORMAT}")
STREAM_TYPE=$(trim "${STREAM_TYPE}")

[ -n "${DAC_DEV}" ] || DAC_DEV="0"
[ -n "${BUFFER_SIZE}" ] || BUFFER_SIZE="2048"
case "${STREAM_TYPE}" in
  wav|WAV|Wav) STREAM_TYPE="wav" ;;
  *)           STREAM_TYPE="raw" ;;
esac

TIMEOUT_CMD=""
timeout -s KILL 1 true 2>/dev/null && TIMEOUT_CMD="timeout -s KILL 5" || {
  timeout -s KILL -t 1 true 2>/dev/null && TIMEOUT_CMD="timeout -s KILL -t 5"
}

CACHED_CAP=""
CACHED_FMT=""

find_usb_card() {
  for c in /proc/asound/card*; do
    [ -f "${c}/usbid" ] || continue
    num="${c#/proc/asound/card}"
    [ -c "/dev/snd/pcmC${num}D${DAC_DEV}p" ] || continue
    TARGET_CARD="${num}"
    return 0
  done
  return 1
}

is_dac_present() {
  TARGET_CARD=""
  case "${DAC_ID}" in
    auto|AUTO|Auto) find_usb_card ;;
    "")             return 1 ;;
    *[!0-9]*)       if [ -L "/proc/asound/${DAC_ID}" ] && [ -f "/proc/asound/${DAC_ID}/id" ]; then
                      TARGET_CARD="${DAC_ID}"
                    else
                      case "${DAC_ID}" in
                        card[0-9]*)
                          num="${DAC_ID#card}"
                          case "${num}" in
                            *[!0-9]*|"") ;;
                            *) [ -f "/proc/asound/card${num}/id" ] && TARGET_CARD="${num}" ;;
                          esac ;;
                      esac
                    fi ;;
    *)              if [ -f "/proc/asound/card${DAC_ID}/id" ] || [ -f "/proc/asound/${DAC_ID}/id" ]; then
                      TARGET_CARD="${DAC_ID}"
                    fi ;;
  esac
  [ -n "${TARGET_CARD}" ]
}

resolve_capture() {
  [ -n "${CACHED_CAP}" ] && [ -n "${CACHED_FMT}" ] && return 0

  cap_auto=0
  case "${CAPTURE_DEV}" in
    auto|AUTO|Auto|"")
      cap_auto=1
      devs=""
      [ -c "/dev/snd/pcmC0D13c" ] && devs="hw:0,13"
      if [ -c "/dev/snd/pcmC0D12c" ] && arecord -l 2>/dev/null | grep -qi "card 0:.*device 12:.*dsnoop"; then
        devs="${devs:+${devs} }hw:0,12"
      fi
      [ -n "${devs}" ] || return 1
      ;;
    *) devs="${CAPTURE_DEV}" ;;
  esac

  fmt_auto=0
  case "${FORMAT}" in
    auto|AUTO|Auto|"")
      fmt_auto=1
      if [ "${STREAM_TYPE}" = "raw" ]; then
        fmts="S32_LE S16_LE"
      else
        fmts="S16_LE"
      fi
      ;;
    *) fmts="${FORMAT}" ;;
  esac

  if [ "${cap_auto}" = "0" ] && [ "${fmt_auto}" = "0" ]; then
    CACHED_CAP="${CAPTURE_DEV}"
    CACHED_FMT="${FORMAT}"
    return 0
  fi

  for dev in ${devs}; do
    for fmt in ${fmts}; do
      if ${TIMEOUT_CMD} arecord -q -D "${dev}" -t raw -f "${fmt}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" -d 1 >/dev/null 2>&1; then
        CACHED_CAP="${dev}"
        CACHED_FMT="${fmt}"
        return 0
      fi
    done
  done
  return 1
}

while true; do
  if is_dac_present; then
    killall -9 arecord aplay >/dev/null 2>&1
    if resolve_capture; then
      if [ "${STREAM_TYPE}" = "raw" ]; then
        arecord -q -D "${CACHED_CAP}" -t raw -f "${CACHED_FMT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
          { aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" -t raw -f "${CACHED_FMT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1; killall -9 arecord >/dev/null 2>&1; }
      else
        arecord -q -D "${CACHED_CAP}" -t wav -f "${CACHED_FMT}" -r 48000 -c 2 --buffer-size="${BUFFER_SIZE}" 2>/dev/null | \
          { aplay -q -D "plughw:${TARGET_CARD},${DAC_DEV}" --buffer-size="${BUFFER_SIZE}" >/dev/null 2>&1; killall -9 arecord >/dev/null 2>&1; }
      fi
      killall -9 arecord aplay >/dev/null 2>&1
      if is_dac_present || { [ "${CACHED_CAP}" = "hw:0,12" ] && [ -c "/dev/snd/pcmC0D13c" ]; }; then
        CACHED_CAP=""; CACHED_FMT=""
      fi
    fi
  fi
  sleep 3
done
EOF
chmod +x /home/root/auto-dac.sh

cat << 'EOF' > /var/lib/webosbrew/init.d/99-autodac
#!/bin/sh
trap '' HUP
killed=0
for p in /proc/[0-9]*; do
  pid="${p#/proc/}"
  [ "$pid" = "$$" ] && continue
  [ -r "$p/cmdline" ] || continue
  if { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh'; then
    kill "$pid" >/dev/null 2>&1 && killed=1
  fi
done
for p in arecord aplay; do
  killall -9 "$p" >/dev/null 2>&1 && killed=1
done
[ "$killed" = "1" ] && sleep 1
/home/root/auto-dac.sh </dev/null >/dev/null 2>&1 &
exit 0
EOF
chmod +x /var/lib/webosbrew/init.d/99-autodac

/var/lib/webosbrew/init.d/99-autodac
```

* **External config (`/var/lib/webosbrew/auto-dac.conf`):** Override any setting (`DAC_ID`, `DAC_DEV`, `CAPTURE_DEV`, `FORMAT`, `BUFFER_SIZE`, `STREAM_TYPE`) cleanly without modifying the script, then restart with `99-autodac` (setting both `CAPTURE_DEV` and `FORMAT` explicitly also skips the 1-second startup probe; see [Troubleshooting](#troubleshooting) for common overrides):
  ```bash
  cat << 'EOF' > /var/lib/webosbrew/auto-dac.conf
  FORMAT="S16_LE"
  BUFFER_SIZE="2048"
  EOF
  /var/lib/webosbrew/init.d/99-autodac
  ```

Audio starts within 3 seconds, then you can close your terminal and Dev Manager for good.

[↑ Back to top](#webos-usb-dac-audio)

---

## Does This Affect TV Storage or RAM?

Only ~1 KB is used for the two script files. Though the command is named `arecord`, the pipe (`|`) passes audio through two 8 KB ALSA ring buffers (16 KB each for `S32_LE`) and an in-RAM kernel pipe directly to `aplay`, writing zero audio files or log files (`>/dev/null 2>&1`) to TV flash storage and causing zero flash or hardware wear.

When no USB DAC is plugged in, `arecord` and `aplay` do not run at all (the loop sleeps at ~0.12 MB RAM and `0.0%` CPU). While playing, runtime memory stays around 1.8 MB and the loop blocks synchronously on the pipe, cleaning up with `killall -9` on unplug so duplicate processes never build up.

---

## Troubleshooting

<details>
<summary><strong>Click to view common fixes and checks</strong></summary>

* **Verify the background script is running:**
  Run `(ps -ef 2>/dev/null || ps) | grep -E "arecord|aplay|auto-dac" | grep -v grep` in SSH. When the DAC is plugged in, you should see 1 `auto-dac.sh`, 1 `arecord`, and 1 `aplay` process.
* **After editing `/home/root/auto-dac.sh` or `/var/lib/webosbrew/auto-dac.conf`:**
  Always run `/var/lib/webosbrew/init.d/99-autodac` (or reboot the TV) so your edits take effect.
* **Manual test prints `Killed` or `Aborted by signal Terminated...` right after starting:**
  An old `auto-dac.sh` is running in the background (on webOS 6 and some BusyBox builds, plain `killall auto-dac.sh` does not match shell scripts). [Step 2](#step-2-test-live-sound-and-buffer-size), [Step 3](#step-3-make-it-automatic-no-terminal-needed), and [Uninstall](#uninstall) all use `/proc` PID matching and `killall -9` to stop it cleanly.
* **No sound after waking TV from Quick Start+ standby:**
  Unplug the USB DAC for 4 seconds and plug it back in so the loop restarts cleanly. Turning Quick Start+ off in TV Settings prevents standby resume issues (wait 60 seconds after turning the TV on before powering it off again so you do not trigger Homebrew Channel's Failsafe Mode).
* **Hearing pops, clicks, or seeing `underrun!!!` errors:**
  Increase `BUFFER_SIZE="2048"` to `BUFFER_SIZE="4096"` in `/var/lib/webosbrew/auto-dac.conf` (or change it in `/home/root/auto-dac.sh`) and re-run `/var/lib/webosbrew/init.d/99-autodac`.
* **Studio USB audio interface or desktop DAC flickers or disconnects:**
  [LG officially rates TV USB 2.0 ports at `5V / 500mA` maximum](https://www.lg.com/us/support/help-library/lg-tv-troubleshooting-a-usb-device-not-recognized--20153139045698). If a power hungry studio interface or desktop DAC (such as the iFi ZEN Air DAC 2 at up to ~3.55W) draws more than 500 mA, plug in its external power adapter or connect it through an AC powered USB hub. Or <sub>*(If you're courageous enough, solder USB ports)*</sub>
* **Want only external speakers with zero TV speaker sound:**
  Hold Volume Down to `0` on your LG remote (takes 1 second and avoids the on screen mute icon), or switch TV Sound Out to Optical Out Device (with Digital Sound Output set to PCM, not Pass Through). Because `hw:0,13` (and `hw:0,12`) is tapped before TV volume control, your external speakers will keep playing normally.
* **USB to Optical combo adapter plays from 3.5mm instead of Optical:**
  Check `aplay -l`. If the optical output is listed as `device 1` instead of `device 0`, change `DAC_DEV="0"` to `DAC_DEV="1"` in `/var/lib/webosbrew/auto-dac.conf` (or change it in `/home/root/auto-dac.sh`) and re-run `/var/lib/webosbrew/init.d/99-autodac`.

</details>

<details>
<summary><strong>First Time Using SSH? Plain-English Walkthrough (Click to expand)</strong></summary>

1. **Open the TV Terminal:** Open [webOS Dev Manager](https://github.com/webosbrew/dev-manager-desktop) on your PC or phone, select your rooted LG TV, and click the **Terminal** tab (or connect via PuTTY as `root`).
2. **Plug in your DAC and power it on:** Plug your USB DAC into the TV's USB port, turn your external speaker or DAC volume knob all the way down first (the TV outputs a 100% digital line level signal), and verify any power button or LED on your DAC is lit up.
3. **Run Step 1:** Paste the 4 lines from [Step 1](#step-1-check-your-tv-first-takes-30-seconds) and press Enter. If your DAC appears in `cat /proc/asound/cards` and `aplay -l`, your TV supports USB audio.
4. **Test sound in Step 2:** Play a video on your TV and paste the [Step 2](#step-2-test-live-sound-and-buffer-size) block. It automatically finds your DAC, picks `hw:0,13` or `hw:0,12`, and picks `S32_LE` or `S16_LE`. Slowly turn up your DAC or speaker knob.
5. **Make it permanent in Step 3:** Press `Ctrl+C` so the prompt returns, then paste [Option 2](#option-2-raw-pcm-mode-full-auto-16-bit-and-24-bit-recommended) in [Step 3](#step-3-make-it-automatic-no-terminal-needed). Wait 3 seconds for audio to start, then close the Terminal for good.

</details>

---

## [Uninstall](https://youtu.be/xMHJGd3wwZk)

Because zero webOS system files or firmware configs are modified, running this universal command gives an instant rollback to stock TV behavior across all webOS versions:

```bash
rm -f /var/lib/webosbrew/init.d/99-autodac /home/root/auto-dac.sh /var/lib/webosbrew/auto-dac.conf && for p in /proc/[0-9]*; do pid="${p#/proc/}"; [ "$pid" = "$$" ] && continue; [ -r "$p/cmdline" ] || continue; { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh' && kill "$pid" 2>/dev/null; done; killall -9 arecord aplay >/dev/null 2>&1
```

[↑ Back to top](#webos-usb-dac-audio)

---

## Credits

* **[nickvsnetworking/webos-audiostream-remote](https://github.com/nickvsnetworking/webos-audiostream-remote)** for documenting the `hw:0,13` (`MARS CAPTURE_TEST`) internal ALSA audio capture device on LG webOS TVs.
* **[`@shanewastaken` (Issue #2)](https://github.com/Quadry92/webos-usb-dac-audio/issues/2) & [`lgtv_research`](https://github.com/shanewastaken/lgtv_research)** for testing and confirming LG OLED C6 (`o26` / `lg115x`) support, lab-verifying bit-perfect 24 bit / 48 kHz capture (`analyze_bitperfect.py`), 96 kHz sweep measurements (`analyze_sweep.py`), and sharing the capture scan tools (`survey.sh`).
* **[webosbrew / OpenLGTV Community](https://github.com/webosbrew/webos-homebrew-channel)** for the Homebrew Channel, `init.d` startup hooks, and [Dev Manager](https://github.com/webosbrew/dev-manager-desktop).
* **[throwaway96/webos-kernel-drivers](https://github.com/throwaway96/webos-kernel-drivers)** for LG webOS SoC and `init.d` documentation.
* **[Slada](https://tv.slada.sk/guides/rooting-guide)** for the webOS rooting guide.
* **AI Assistance** for help with hotplug script structure and documentation formatting (Argon 4 High / Gemini).
