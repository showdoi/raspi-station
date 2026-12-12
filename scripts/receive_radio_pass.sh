#!/bin/bash
#
# Purpose: Record ISS or amateur satellite audio for a scheduled pass.
#
# Input parameters:
#   1. Target name
#   2. Recording file name (without extension)
#   3. TLE file
#   4. Pass start epoch
#   5. Pass duration seconds
#   6. Maximum elevation
#   7. Travel direction
#   8. Travel side
#   9. Target category (ISS / amateur)
#  10. Signal mode
#  11. Downlink frequency MHz
#  12. SDR device ID
#  13. Gain
#  14. Frequency offset
#  15. Bias tee flag

# import common lib and settings
. "$HOME/.noaa-v2.conf"
. "$NOAA_HOME/scripts/common.sh"

TARGET_NAME=$1
FILE_NAME=$2
TLE_FILE=$3
START_EPOCH=$4
TIMER=$5
MAX_ELEV=$6
DIRECTION=$7
PASS_SIDE=$8
TARGET_CATEGORY=$9
SIGNAL_MODE=${10}
DOWNLINK_FREQ=${11}
DEVICE_ID=${12}
GAIN=${13}
FREQ_OFFSET=${14}
BIAS_TEE=${15}

eval "$(python3 "$SCRIPTS_DIR/tools/radio_targets.py" --audio-shell)"

DATE_DIR=$(date --utc --date="@${START_EPOCH}" +%Y%m%d)
RADIO_AUDIO_DIR="${NOAA_AUDIO_OUTPUT%/noaa}/radio"
RADIO_IMAGE_DIR="${IMAGE_OUTPUT}/radio"
mkdir -p "${RADIO_AUDIO_DIR}/${DATE_DIR}" "${RADIO_IMAGE_DIR}/${DATE_DIR}"

WAV_FULL_PATH="${RADIO_AUDIO_DIR}/${DATE_DIR}/${FILE_NAME}.wav"
WAV_REL_PATH="radio/${DATE_DIR}/${FILE_NAME}.wav"
SPEC_FULL_PATH="${RADIO_IMAGE_DIR}/${DATE_DIR}/${FILE_NAME}.png"
SPEC_REL_PATH="radio/${DATE_DIR}/${FILE_NAME}.png"

BIAS_ARG=""
if [ "${BIAS_TEE}" == "true" ]; then
  BIAS_ARG="-B 1"
fi

DEMOD_MODE="fm"
if [ "${SIGNAL_MODE}" == "ssb_cw" ]; then
  DEMOD_MODE="usb"
fi

log "Starting radio recording: ${TARGET_NAME} ${SIGNAL_MODE} ${DOWNLINK_FREQ} MHz for ${TIMER}s" "INFO"

$RTL_FM -d "${DEVICE_ID}" \
  -f "${DOWNLINK_FREQ}"M \
  -M "${DEMOD_MODE}" \
  -s "${RADIO_AUDIO_SAMPLE_RATE}" \
  -g "${GAIN}" \
  -p "${FREQ_OFFSET}" \
  ${BIAS_ARG} \
  -E dc \
  2>/dev/null \
  | $SOX -t raw -r "${RADIO_AUDIO_SAMPLE_RATE}" -e signed -b 16 -c 1 - \
      "${WAV_FULL_PATH}" trim 0 "${TIMER}"

if [ ! -f "${WAV_FULL_PATH}" ] || [ ! -s "${WAV_FULL_PATH}" ]; then
  log "Radio recording failed for ${TARGET_NAME}: WAV file missing or empty" "ERROR"
  $SQLITE3 "$DB_FILE" "INSERT INTO radio_recordings \
    (pass_start, target_category, satellite_name, signal_mode, downlink_freq, device_id, gain, \
     decoder_status, decoder_message, created_at, updated_at) \
    VALUES (${START_EPOCH}, '${TARGET_CATEGORY}', '${TARGET_NAME}', '${SIGNAL_MODE}', ${DOWNLINK_FREQ}, \
            ${DEVICE_ID}, ${GAIN}, 'failed', 'WAV file missing or empty', $(date +%s), $(date +%s));"
  exit 1
fi

"${AUDIO_PROC_DIR}/spectrogram.sh" "${WAV_FULL_PATH}" "${SPEC_FULL_PATH}" "${TARGET_NAME}" "${SIGNAL_MODE}"

RECORDING_ID=$($SQLITE3 "$DB_FILE" "INSERT INTO radio_recordings \
  (pass_start, target_category, satellite_name, signal_mode, downlink_freq, audio_path, raw_audio_path, \
   wav_expires_at, spectrogram_path, audio_duration_sec, sample_rate, gain, device_id, \
   decoder_status, decoder_message, created_at, updated_at) \
  VALUES (${START_EPOCH}, '${TARGET_CATEGORY}', '${TARGET_NAME}', '${SIGNAL_MODE}', ${DOWNLINK_FREQ}, '', '${WAV_REL_PATH}', \
          $(($(date +%s) + ${RADIO_AUDIO_RETENTION_MINUTES} * 60)), '${SPEC_REL_PATH}', ${TIMER}, ${RADIO_AUDIO_SAMPLE_RATE}, \
          ${GAIN}, ${DEVICE_ID}, 'recorded', '', $(date +%s), $(date +%s)); \
  SELECT last_insert_rowid();")

log "Recorded ${TARGET_NAME} as recording id ${RECORDING_ID}" "INFO"

# Schedule delayed WAV-to-OGG conversion after the short WAV retention window.
at now + "${RADIO_AUDIO_RETENTION_MINUTES}" minutes <<< "$NOAA_HOME/scripts/audio_processors/convert_radio_audio.sh ${RECORDING_ID}"
