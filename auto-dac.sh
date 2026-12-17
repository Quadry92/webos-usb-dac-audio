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
