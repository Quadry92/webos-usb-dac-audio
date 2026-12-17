---
title: "Direct USB Audio on Rooted LG webOS TVs: Setup & Engineering"
layout: default
nav_order: 1
permalink: /
description: "Direct Linux kernel ALSA USB audio for rooted LG webOS TVs (webOS 6 to 26), delivering up to lab-verified bit-perfect 24-bit / 48 kHz LPCM across UAC1 and UAC2 DACs with zero DRM restrictions, zero config edits, and simultaneous TV plus USB speakers."
---

# Direct USB Audio on Rooted LG webOS TVs
{: .fs-8 }

First published publicly on **November 17, 2026**, [`webos-usb-dac-audio`](https://github.com/Quadry92/webos-usb-dac-audio) routes uncompressed stereo LPCM straight from a rooted LG TV's Linux ALSA capture tap to any class-compliant USB DAC, USB-to-Optical adapter, or studio interface. Hardware tests across **webOS 6, webOS 25, and webOS 26** (`o20n`, `k8lpn`, `o26`) confirmed daily plug-and-play operation with **0 of 1,728,000 samples differing** at 24-bit / 48 kHz on supported SoCs (`0.00 ppm` HDMI clock lock) and zero webOS system config changes.
{: .fs-5 .fw-300 }

[Audio Engineering & FAQ](/webos-usb-dac-audio/architecture/){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[GitHub Repo](https://github.com/Quadry92/webos-usb-dac-audio){: .btn .fs-5 .mb-4 .mb-md-0 }

---

## Direct Kernel ALSA vs. Hidden webOS Sound Out Flags

Newer LG TVs dropped the 3.5mm headphone jack and omit USB audio from normal Sound Out menus, though LG still ships the Linux `snd-usb-audio` driver inside many TV kernels. On a rooted TV, you can either edit hidden webOS `configd` Sound Out flags or pipe kernel ALSA directly with `arecord` and `aplay`. Here is how the two architectures compare in practice.

| Engineering Axis | Direct Kernel ALSA (`webos-usb-dac-audio`) | Hidden webOS Sound Out UI Flag (`configd`) |
| :--- | :--- | :--- |
| **Supported webOS versions** | OS-independent kernel ALSA, verified across **webOS 6, 25, and 26** (expected on webOS 4+ with `snd-usb-audio` and a capture tap) | Tied to newer webOS 22+ Sound Out branches (older sets lack the flag and fall back to audio capture anyway) |
| **UAC1 & UAC2 DAC format support** | Kernel `snd-usb-audio` exposes device `Altset` formats and ALSA [`plughw:`](https://www.alsa-project.org/alsa-doc/alsa-lib/pcm_plugins.html) converts `S16_LE`, `S24_3LE`, and `S32_LE` automatically | System `audiod` mixers hardcoded to `S16_LE` can leave 24/32-bit-only UAC2 DACs silent without binary shims |
| **Audio quality** | Up to **lab-verified bit-perfect 24-bit / 48 kHz** (`0 / 1,728,000` sample diff on `o26`, native 16-bit / 48 kHz on `k8lpn` and `o20n`) | Passes through webOS `audiod` headset and Sound Out mixing stack |
| **TV speakers + LG EQ / Sound Modes** | Both TV speakers and external USB speakers play together at full volume with LG EQ and sound modes unlocked (or hold Vol Down to `0` in 1 second for USB-only, no mute icon) | Exclusive single output mutes TV speakers and locks out LG sound modes and EQ |
| **Volume staging** | Fixed **0 dBFS (100%) digital line-level** feed for your amp or DAC knob, avoiding 16-bit digital attenuation loss (~6.02 dB/bit, [Analog Devices MT-001](https://www.analog.com/media/en/training-seminars/tutorials/MT-001.pdf)) | TV remote scales software volume inside webOS |
| **System files & rollback** | Pure POSIX shell script, zero edits to `com.webos.service.config` or `audiod`, 1-line 100% rollback | Persists flag edits inside internal `configd` databases or requires extra app repos and watchers |
| **DRM & HDMI sources** | Captures post-decode final mix cleanly across Netflix, Prime Video, Hotstar, PS5, and Mac HDCP inputs | Depends on `audiod` routing policy |

### Lab-Verified Capture Quality and Broad Hardware Support
Independent measurements in [`shanewastaken/lgtv_research`](https://github.com/shanewastaken/lgtv_research#lg-c6-o26-findings) using [`analyze_bitperfect.py`](https://github.com/shanewastaken/lgtv_research/blob/main/tools/analyze_bitperfect.py) confirmed `hw:0,13` on LG OLED `o26` outputs a **100% bit-perfect 24-bit / 48 kHz copy** of the final mix, with **0 of 1,728,000 samples differing** across `±1 LSB` and `−100 dBFS` tones, strictly zeroed bottom 8 bits in `S32_LE`, and `0.00 ppm` HDMI clock lock across 15.5 seconds. Bit depth depends on the TV's SoC, with physical testing confirming uncompressed 16-bit / 48 kHz LPCM on Realtek `k8lpn` and LG OLED `o20n`. Because the Linux kernel `snd-usb-audio` driver exposes each DAC's supported `Altset` hardware constraints and ALSA [`plughw:`](https://www.alsa-project.org/alsa-doc/alsa-lib/pcm_plugins.html) negotiates `S16_LE`, `S24_3LE`, and `S32_LE` automatically, pure 24/32-bit UAC2 DACs, UAC1 dongles, USB-to-Optical converters, and class-compliant studio interfaces all work without custom binary patches.

### Automatic Daily Plug-In and Plug-Out With Zero DRM Blocking
Because `hw:0,13` (or `hw:0,12` `dsnoop`) taps post-decoder LPCM on the final stereo mix, Widevine and PlayReady streaming apps (Prime Video, Netflix, Hotstar) and HDCP HDMI inputs (PS5, Mac) play without muting and remain bit-identical whether TV speakers are active, at volume `0`, muted, or set to Optical. Paste [Step 3](#step-3) once and close SSH for good. Plugging in your USB DAC starts playback within 3 seconds (`DAC_ID="auto"`, `CAPTURE_DEV="auto"`, `FORMAT="auto"`), unplugging stops `arecord` and `aplay` immediately at `0.0%` CPU and `~0.12 MB` idle RAM (`~1.8 MB` active, zero flash writes), and rebooting resumes automatically.

### Lip-Sync Timing and Full-Volume Dual Speakers
At `--buffer-size=2048` (`42.67 ms` per ALSA ring buffer at 48 kHz), both the capture and playback buffers sit comfortably below **[Recommendation ITU-R BT.1359-1](https://www.itu.int/rec/R-REC-BT.1359/en)**'s `-125 ms` broadcast lip-sync detectability limit. Because `hw:0,13` and `hw:0,12` tap audio before the TV's internal speaker DSP delay, dual-speaker timing aligns cleanly across physically tested TVs (Realtek `k8lpn` on webOS 25 including Game Optimizer, LG OLED C1 `o20n` on webOS 6.5.3, and LG OLED C6 `o26` on webOS 26 with PS5 HDMI) with zero perceptible delay and zero audible echo. Both TV speakers and external USB speakers play together at full normal or loud volume, anchoring dialogue at screen height while external speakers widen stereo separation and bass. Only want external sound? Holding Volume Down to `0` on the LG remote takes 1 second and avoids any on-screen mute icon.

```text
[ TV Internal ALSA Tap (hw:0,13 / hw:0,12) ] ──(Uncompressed 48kHz LPCM)──> [ snd-usb-audio + plughw: ] ──> [ USB DAC / Optical / Studio Monitors ]
```

{: .warning }
> `hw:0,13` (and `hw:0,12` where used) captures audio before the TV's volume control, sending a fixed 0 dBFS (100%) digital line-level signal to your USB DAC with TV volume at `0` or muted. Start with your **external amp knob or DAC volume** turned down low when first plugging in (your TV speakers can stay at any normal or loud volume). If you plug sensitive headphones or IEMs into a buttonless USB dongle DAC, check `amixer -c <CardID> scontrols` before putting them on.

---

## Verified on Physical TVs (webOS 6 Through webOS 26)

| TV Model | Chipset / SoC | webOS & Kernel | Capture Tap & Format | Verified DAC & Results |
| :--- | :--- | :--- | :--- | :--- |
| **LG 43UR8050PSB** (43" UHD) | Realtek `k8lpn` | **webOS 25** (`10.3.1-3001`) | `hw:0,13` (`MARS CAPTURE_TEST`), `S16_LE` & `S32_LE` 48 kHz (native 16-bit bus), `-t raw` | **Audiocular Aura** → Mitashi TWR-8480, Prime Video, Netflix, Hotstar, zero echo |
| **LG OLED55C1PSA** (55" OLED C1) | LX/Alpha `o20n` (`lg115x`) | **webOS 6** (`6.5.3-47`) | `hw:0,12` (`Capture for dsnoop`), `S16_LE` 48 kHz, `-t raw` | **iFi ZEN Air DAC 2**, [zero echo & zero delay confirmed](https://www.reddit.com/r/webos/s/HtLsc9rHbN) (guided setup, Reddit hardware test) |
| **LG OLED42C6PUA** (42" OLED C6) | LX/Alpha `o26` (`lg115x`) | **webOS 26** (`11.2.0`), Linux `6.12.44` | `hw:0,13` (unnamed mix), **bit-perfect** 24-bit (`S32_LE`) 48 kHz, `-t raw` | **Fosi Audio DS2**, HDMI PS5 & Mac audio ([Issue #2](https://github.com/Quadry92/webos-usb-dac-audio/issues/2), [`lgtv_research`](https://github.com/shanewastaken/lgtv_research)) |

Any rooted LG TV whose kernel ships `snd-usb-audio`, an ALSA capture tap, and working [`webosbrew`](https://github.com/webosbrew/webos-homebrew-channel) `init.d` startup can run this setup (webOS `< 4.0` requires Homebrew Channel `v0.8.0+` for boot autostart due to earlier boot-hook limits tracked in [Issue #124](https://github.com/webosbrew/webos-homebrew-channel/issues/124) and [Issue #267](https://github.com/webosbrew/webos-homebrew-channel/issues/267)). Check SoC families on [`throwaway96/webos-kernel-drivers`](https://github.com/throwaway96/webos-kernel-drivers), or run [Step 1](#step-1) on untested MStar or MediaTek models.

Keep USB bus power in mind for desktop DACs and studio interfaces: [LG rates TV USB 2.0 ports at 5V / 500mA maximum](https://www.lg.com/us/support/help-library/lg-tv-troubleshooting-a-usb-device-not-recognized--20153139045698). Higher-draw hardware (such as the bus-powered iFi ZEN Air DAC 2 at up to ~3.55W max signal, or multi-channel studio interfaces) should connect through an AC-powered USB hub, or use an external DC power brick if your unit has one.

<div data-nosnippet markdown="block">
<details markdown="block">
<summary><strong>16-bit vs. 24-bit Bit-Perfect: Does It Actually Matter? (Plus 3-Second SoC Bit Check)</strong></summary>

Exact bit depth depends completely on your TV's SoC. LG OLED `o26` exposes a lab-verified bit-perfect 24-bit bus, while direct bit inspection on Realtek `k8lpn` (`0` of `192,000` `S32_LE` samples non-zero below bit 16, though `S32_LE` plays cleanly) and LG OLED `o20n` (`hw:0,12`, `S16_LE`) confirmed 16-bit / 48 kHz output.

If your TV's SoC outputs 16-bit uncompressed raw PCM instead of 24-bit bit-perfect, do not stress over it. To human ears on speakers (and almost all headphones), uncompressed 16-bit / 48 kHz raw PCM (96 dB dynamic range) and 24-bit bit-perfect sound virtually identical. In a real living room, the gap is strictly on paper and audiophile peace of mind.

Where you **will** hear a clear difference right away is dropping lossy wireless compression like Bluetooth SBC or AAC for direct uncompressed USB LPCM, which both 16-bit and 24-bit deliver cleanly.

**Check if your TV's SoC has a true 24-bit bus (requires `node`, built into webOS 5+, takes 3 seconds in SSH while any video plays):**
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
`true24bit: 0` means a native 16-bit bus. High `true24bit` with `bottom8: 0` means a true 24-bit bus.

</details>
</div>

---

## Setup Guide (3 Steps)

Requires [a rooted LG webOS TV](https://tv.slada.sk/guides/rooting-guide), [Homebrew Channel](https://github.com/webosbrew/webos-homebrew-channel), and [webOS Dev Manager](https://github.com/webosbrew/dev-manager-desktop) (or any SSH client).

### Step 1: 30-Second Read-Only Pre-Flight Check
{: #step-1 }

Plug in your USB DAC, start with your external amp knob or DAC volume turned down low, and run these read-only checks:

```bash
nyx-cmd DeviceInfo query device_name
cat /proc/asound/cards
aplay -l
arecord -l
```

If your DAC appears in `cat /proc/asound/cards` and `aplay -l`, your kernel includes `snd-usb-audio` ([Step 2](#step-2) and [Step 3](#step-3) detect your DAC, tap, and format automatically, so only note the **Card ID** inside `[ ]` from `cat /proc/asound/cards`, not `aplay -l`, if using multiple USB DACs or `amixer`). If your DAC does **not** appear at all, your kernel lacks `snd-usb-audio`, so use [nickvsnetworking/webos-audiostream-remote](https://github.com/nickvsnetworking/webos-audiostream-remote) over Wi-Fi instead.

[Step 2](#step-2) and [Step 3](#step-3) automatically test `hw:0,13` first and fall back to `hw:0,12` if `device 12` is `dsnoop`. On untested TVs with other unnamed capture nodes (`hw:0,10` through `hw:0,15`), run this read-only scan loop while media plays (auto-detects BusyBox `timeout`, skip `FARFIELD`, `Mic`, `WoV`, `PDM`, and `Feedback` entries because opening unknown mic or feedback nodes can crash a TV):

```bash
T=""
timeout -s KILL 1 true 2>/dev/null && T="timeout -s KILL 5" || { timeout -s KILL -t 1 true 2>/dev/null && T="timeout -s KILL -t 5"; }
for d in 0,10 0,11 0,12 0,13 0,14 0,15; do
  n=$($T arecord -q -D plughw:$d -f S16_LE -r 48000 -c 2 -d 3 -t raw 2>/dev/null | tr -d '\000' | wc -c)
  echo "plughw:$d -> $n non-zero bytes"
done
```

<div data-nosnippet markdown="block">

*(Non-zero bytes just means the tap is active, though some taps carry raw static like `hw:0,10` or `hw:0,12` on `o26`, so test active candidates in [Step 2](#step-2). For safely surveying untested LG models without opening audio nodes first, see `scripts/survey.sh` in [`shanewastaken/lgtv_research`](https://github.com/shanewastaken/lgtv_research)).*

</div>

### Step 2: Live Full-Auto Test
{: #step-2 }

Play any video or song on your TV and run this single self-detecting block (clears any old background script, detects your USB DAC, picks `hw:0,13` or `dsnoop` `hw:0,12`, and picks `S32_LE` or `S16_LE` at `--buffer-size=2048`):

```bash
for p in /proc/[0-9]*; do pid="${p#/proc/}"; [ "$pid" = "$$" ] && continue; [ -r "$p/cmdline" ] || continue; { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh' && kill "$pid" 2>/dev/null; done; killall -9 arecord aplay >/dev/null 2>&1; sleep 1
T=""; timeout -s KILL 1 true 2>/dev/null && T="timeout -s KILL 5" || { timeout -s KILL -t 1 true 2>/dev/null && T="timeout -s KILL -t 5"; }
CARD=""; for c in /proc/asound/card*; do [ -f "$c/usbid" ] || continue; n="${c#/proc/asound/card}"; [ -c "/dev/snd/pcmC${n}D0p" ] && { CARD="$n"; break; }; done
DEVS=""; [ -c /dev/snd/pcmC0D13c ] && DEVS="hw:0,13"; [ -c /dev/snd/pcmC0D12c ] && arecord -l 2>/dev/null | grep -qi "card 0:.*device 12:.*dsnoop" && DEVS="${DEVS:+${DEVS} }hw:0,12"
CAP=""; FMT=""; for d in $DEVS; do for f in S32_LE S16_LE; do $T arecord -q -D "$d" -t raw -f "$f" -r 48000 -c 2 --buffer-size=2048 -d 1 >/dev/null 2>&1 && { CAP="$d"; FMT="$f"; break 2; }; done; done
echo "Detected -> DAC card: ${CARD:-NOT FOUND} | Tap: ${CAP:-NOT FOUND} | Format: ${FMT:-NOT FOUND}"
[ -n "$CARD" ] && [ -n "$CAP" ] && arecord -D "$CAP" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},0" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048
```

Slowly turn up your external amp or DAC knob. Once you hear clean sound, press `Ctrl+C` and move straight to [Step 3](#step-3).

<div data-nosnippet markdown="block">
<details markdown="block">
<summary><strong>Only if Step 2 printed an error or you need a custom override (Click to expand)</strong></summary>

If you see `underrun!!!` lines or hear pops, raise `2048` to `4096` in both places above. If it prints `Killed` or `Aborted by signal Terminated...`, run [Uninstall](#uninstall) first and retry [Step 2](#step-2). For a custom tap or subdevice on an untested TV (such as `plughw:0,13`, `S16_LE` only, or `DEV="1"` for a USB-to-Optical adapter on device 1), set `CARD`, `CAP`, `FMT`, and `DEV` manually using your numbers from [Step 1](#step-1):
```bash
CARD="2"; CAP="hw:0,13"; FMT="S16_LE"; DEV="0"
arecord -D "$CAP" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048 | aplay -D "plughw:${CARD},${DEV}" -t raw -f "$FMT" -r 48000 -c 2 --buffer-size=2048
```

</details>
</div>

### Step 3: Paste-Once Automatic Hotplug Daemon (Full Auto)
{: #step-3 }

Detects your USB DAC via [`sound/usb/proc.c`](https://github.com/torvalds/linux/blob/master/sound/usb/proc.c) (`/proc/asound/card*/usbid` + `/dev/snd/pcmC*D*p`), auto-picks `hw:0,13` or `dsnoop` `hw:0,12` and `S32_LE` or `S16_LE`, handles Card IDs, numbers, or `card<N>` inputs cleanly, uses a universal `/proc` PID cleaner in `99-autodac`, breaks stalled capture pipes cleanly with `killall -9` on unplug, and skips ALSA's [2 GiB WAV limit (`aplay.c`)](https://github.com/alsa-project/alsa-utils/blob/master/aplay/aplay.c):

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

Put personal overrides (`FORMAT="S16_LE"`, `BUFFER_SIZE="4096"`, `DAC_DEV="1"`, `CAPTURE_DEV="hw:0,12"`, or `STREAM_TYPE="wav"`) into `/var/lib/webosbrew/auto-dac.conf` and run `/var/lib/webosbrew/init.d/99-autodac`. Setting both `CAPTURE_DEV` and `FORMAT` skips the 1-second startup probe. See [Troubleshooting](/webos-usb-dac-audio/architecture/#troubleshooting) for details.

### Uninstall (1 Line)
{: #uninstall }

Because zero webOS system files or firmware configs are ever modified, running this universal command gives an instant 100% rollback to stock TV behavior across all webOS versions:

```bash
rm -f /var/lib/webosbrew/init.d/99-autodac /home/root/auto-dac.sh /var/lib/webosbrew/auto-dac.conf && for p in /proc/[0-9]*; do pid="${p#/proc/}"; [ "$pid" = "$$" ] && continue; [ -r "$p/cmdline" ] || continue; { tr '\0' ' ' < "$p/cmdline"; } 2>/dev/null | grep -q '/home/root/[a]uto-dac.sh' && kill "$pid" 2>/dev/null; done; killall -9 arecord aplay >/dev/null 2>&1
```
