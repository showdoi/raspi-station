#!/bin/bash
#
# Purpose: Produce a spectrogram for a radio recording.
#
# Input parameters:
#   1. Input WAV file
#   2. Output PNG file
#   3. Target name (metadata title)
#   4. Signal mode (metadata comment)

. "$HOME/.noaa-v2.conf"
. "$NOAA_HOME/scripts/common.sh"

IN_WAV_FILE=$1
OUT_PNG_FILE=$2
CHART_TITLE=$3
CHART_COMMENT=$4

mkdir -p "$(dirname "${OUT_PNG_FILE}")"

$FFMPEG -hide_banner -loglevel error -y \
  -i "${IN_WAV_FILE}" \
  -lavfi "showspectrumpic=s=400x800:orientation=1:saturation=1:gain=0.3:color=intensity:legend=1" \
  "${OUT_PNG_FILE}"

log "Generated spectrogram ${OUT_PNG_FILE} for ${CHART_TITLE} ${CHART_COMMENT}" "INFO"
