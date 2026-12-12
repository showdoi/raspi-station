#!/bin/bash
#
# Purpose: Convert a retained raw WAV recording to OGG and remove the WAV.
#
# Input parameter: radio_recordings row ID

. "$HOME/.noaa-v2.conf"
. "$NOAA_HOME/scripts/common.sh"

eval "$(python3 "$SCRIPTS_DIR/tools/radio_targets.py" --audio-shell)"

RECORDING_ID=$1

if [ -z "${RECORDING_ID}" ]; then
  log "convert_radio_audio.sh requires a recording ID" "ERROR"
  exit 1
fi

read -r RAW_REL_PATH SAMPLE_RATE < <($SQLITE3 "$DB_FILE" "SELECT raw_audio_path, sample_rate FROM radio_recordings WHERE id = ${RECORDING_ID};")
OGG_QUALITY=${RADIO_AUDIO_OGG_QUALITY}

if [ -z "${RAW_REL_PATH}" ]; then
  log "Recording ${RECORDING_ID} has no raw WAV; conversion skipped" "WARN"
  exit 0
fi

AUDIO_BASE="${NOAA_AUDIO_OUTPUT%/noaa}"
RAW_FULL_PATH="${AUDIO_BASE}/${RAW_REL_PATH}"
OGG_REL_PATH="${RAW_REL_PATH%.wav}.ogg"
OGG_FULL_PATH="${AUDIO_BASE}/${OGG_REL_PATH}"

if [ ! -f "${RAW_FULL_PATH}" ]; then
  $SQLITE3 "$DB_FILE" "UPDATE radio_recordings SET decoder_status = 'failed', decoder_message = 'Raw WAV missing during conversion', updated_at = $(date +%s) WHERE id = ${RECORDING_ID};"
  log "Raw WAV missing for recording ${RECORDING_ID}: ${RAW_FULL_PATH}" "ERROR"
  exit 1
fi

if ! $FFMPEG -hide_banner -loglevel error -y -i "${RAW_FULL_PATH}" -c:a libvorbis -q:a "${OGG_QUALITY}" "${OGG_FULL_PATH}"; then
  $SQLITE3 "$DB_FILE" "UPDATE radio_recordings SET decoder_status = 'failed', decoder_message = 'OGG conversion failed', updated_at = $(date +%s) WHERE id = ${RECORDING_ID};"
  log "OGG conversion failed for recording ${RECORDING_ID}" "ERROR"
  exit 1
fi

rm -f "${RAW_FULL_PATH}"

$SQLITE3 "$DB_FILE" "UPDATE radio_recordings SET audio_path = '${OGG_REL_PATH}', raw_audio_path = '', wav_expires_at = NULL, decoder_status = 'completed', decoder_message = '', updated_at = $(date +%s) WHERE id = ${RECORDING_ID};"

log "Converted recording ${RECORDING_ID} to OGG: ${OGG_REL_PATH}" "INFO"
