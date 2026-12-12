#!/bin/bash
#
# Purpose: Schedule ISS and configured amateur satellite audio recordings.
#
# Input parameters:
#   1. Prediction start epoch seconds
#   2. Prediction end epoch seconds
#
# Example:
#   ./schedule_radio_captures.sh 1765000000 1765086399

# import common lib and settings
. "$HOME/.noaa-v2.conf"
. "$NOAA_HOME/scripts/common.sh"

START_TIME_MS=$1
END_TIME_MS=$2

TARGET_LINES=$(python3 "$SCRIPTS_DIR/tools/radio_targets.py" --target-lines)

if [ -z "${TARGET_LINES}" ]; then
  log "No radio targets configured in settings.yml" "WARN"
  exit 0
fi

while IFS='|' read -r TARGET_CATEGORY TARGET_NAME TLE_NAME TLE_FILE_NAME DOWNLINK_FREQ SIGNAL_MODE MIN_ELEV DEVICE_ID GAIN FREQ_OFFSET BIAS_TEE; do
  [ -z "${TARGET_NAME}" ] && continue

  TLE_FILE="${NOAA_HOME}/tmp/${TLE_FILE_NAME}"
  if [ ! -f "${TLE_FILE}" ]; then
    log "Skipping ${TARGET_NAME}: TLE file ${TLE_FILE} not found" "WARN"
    continue
  fi

  if ! grep -qF "${TLE_NAME}" "${TLE_FILE}"; then
    log "Skipping ${TARGET_NAME}: TLE name ${TLE_NAME} not found in ${TLE_FILE_NAME}" "WARN"
    continue
  fi

  predict_start=$($PREDICT -t "${TLE_FILE}" -p "${TLE_NAME}" "${START_TIME_MS}" | head -1)
  predict_end=$($PREDICT   -t "${TLE_FILE}" -p "${TLE_NAME}" "${START_TIME_MS}" | tail -1)
  max_elev=$($PREDICT      -t "${TLE_FILE}" -p "${TLE_NAME}" "${START_TIME_MS}" | awk -v max=0 '{if($5>max){max=$5}}END{print max}')
  azimuth_at_max=$($PREDICT -t "${TLE_FILE}" -p "${TLE_NAME}" "${START_TIME_MS}" | awk -v max=0 -v az=0 '{if($5>max){max=$5;az=$6}}END{print az}')

  if [ -z "${predict_start}" ] || [ -z "${predict_end}" ]; then
    log "No predictable pass returned for ${TARGET_NAME}" "WARN"
    continue
  fi

  end_epoch_time=$(echo "${predict_end}" | cut -d " " -f 1)
  starting_azimuth=$(echo "${predict_start}" | awk '{print $6}')

  while [ "$(date --date="@${end_epoch_time}" +"%s")" -le "${END_TIME_MS}" ]; do
    start_datetime=$(echo "$predict_start" | cut -d " " -f 3-4)
    start_epoch_time=$(echo "$predict_start" | cut -d " " -f 1)
    start_time_seconds=$(echo "$start_datetime" | cut -d " " -f 2 | cut -d ":" -f 3)
    timer=$(expr "${end_epoch_time}" - "${start_epoch_time}" + "${start_time_seconds}")
    file_date_ext=$(date --utc --date="${start_datetime}" +%Y%m%d-%H%M%S)

    if [ "${max_elev}" -gt "${MIN_ELEV}" ]; then
      direction="null"
      if [ "$starting_azimuth" -le 90 ] || [ "$starting_azimuth" -ge 270 ]; then
        direction="Southbound"
      else
        direction="Northbound"
      fi

      pass_side="W"
      if [ "$azimuth_at_max" -ge 0 ] && [ "$azimuth_at_max" -le 180 ]; then
        pass_side="E"
      fi

      mail_arg=""
      if [ "${DISABLE_AT_MAIL}" == "true" ]; then
        mail_arg="-M"
      fi

      printf -v safe_name "%q" "$(echo "${TARGET_NAME}" | sed 's/ /-/g')"
      log "Scheduling radio recording: ${TARGET_NAME} ${file_date_ext} ${max_elev}°" "INFO"

      job_output=$(echo "${NOAA_HOME}/scripts/receive_radio_pass.sh \"${TARGET_NAME}\" ${safe_name}-${file_date_ext} \"${TLE_FILE}\" \
                                                          ${start_epoch_time} ${timer} ${max_elev} ${direction} ${pass_side} \
                                                          \"${TARGET_CATEGORY}\" \"${SIGNAL_MODE}\" ${DOWNLINK_FREQ} ${DEVICE_ID} ${GAIN} ${FREQ_OFFSET} ${BIAS_TEE}" \
                    | at "$(date --date="TZ=\"UTC\" ${start_datetime}" +"%H:%M %D")" ${mail_arg} 2>&1)

      at_job_id=$(echo "$job_output" | sed -n 's/.*job \([0-9]\+\) at.*/\1/p')
      if [ -z "${at_job_id}" ]; then
        log "Issue scheduling radio job: ${job_output}" "WARN"
      else
        log "Scheduled radio recording with job id: ${at_job_id}" "INFO"
        $SQLITE3 "$DB_FILE" "INSERT OR REPLACE INTO predict_passes \
          (sat_name, pass_start, pass_end, max_elev, pass_start_azimuth, azimuth_at_max, direction, at_job_id, \
           target_category, signal_mode, downlink_freq, is_active) \
          VALUES (\"${TARGET_NAME}\", ${start_epoch_time}, ${end_epoch_time}, ${max_elev}, ${starting_azimuth}, ${azimuth_at_max}, \
                  '${direction}', ${at_job_id}, '${TARGET_CATEGORY}', '${SIGNAL_MODE}', ${DOWNLINK_FREQ}, 1);"
      fi
    fi

    next_predict=$(expr "${end_epoch_time}" + 60)
    predict_start=$($PREDICT -t "${TLE_FILE}" -p "${TLE_NAME}" "${next_predict}" | head -1)
    predict_end=$($PREDICT   -t "${TLE_FILE}" -p "${TLE_NAME}" "${next_predict}" | tail -1)
    max_elev=$($PREDICT      -t "${TLE_FILE}" -p "${TLE_NAME}" "${next_predict}" | awk -v max=0 '{if($5>max){max=$5}}END{print max}')
    azimuth_at_max=$($PREDICT -t "${TLE_FILE}" -p "${TLE_NAME}" "${next_predict}" | awk -v max=0 -v az=0 '{if($5>max){max=$5;az=$6}}END{print az}')
    end_epoch_time=$(echo "${predict_end}" | cut -d " " -f 1)
    starting_azimuth=$(echo "${predict_start}" | awk '{print $6}')
  done
done <<< "${TARGET_LINES}"
