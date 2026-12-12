<?php

namespace App\Models;

class Recording extends \Lib\Model {
  public $list;
  public $recording;

  public function getList($page, $per_page) {
    $query = $this->db_conn->prepare("SELECT r.id,
                                             r.pass_start,
                                             r.target_category,
                                             r.satellite_name,
                                             r.signal_mode,
                                             r.downlink_freq,
                                             r.audio_path,
                                             r.raw_audio_path,
                                             r.wav_expires_at,
                                             r.spectrogram_path,
                                             r.audio_duration_sec,
                                             r.sample_rate,
                                             r.gain,
                                             r.device_id,
                                             r.sstv_image_path,
                                             r.cw_text,
                                             r.decoder_status,
                                             r.decoder_message,
                                             p.max_elev,
                                             p.pass_end,
                                             p.pass_start_azimuth,
                                             p.direction,
                                             p.azimuth_at_max
                                      FROM radio_recordings r
                                      LEFT JOIN predict_passes p
                                        ON r.pass_start = p.pass_start
                                      ORDER BY r.pass_start DESC LIMIT ? OFFSET ?;");
    $query->bindValue(1, $per_page);
    $query->bindValue(2, $per_page * ($page - 1));
    $result = $query->execute();

    $recordings = [];
    $i = 0;
    while ($row = $result->fetchArray()) {
      $recordings[$i] = $row;
      $i++;
    }

    $this->list = $recordings;
  }

  public function totalPages($per_page) {
    $total = $this->db_conn->querySingle("SELECT count() FROM radio_recordings;");
    return ceil($total / $per_page);
  }

  public function getDetails($id) {
    $query = $this->db_conn->prepare("SELECT r.*,
                                             p.max_elev,
                                             p.pass_end,
                                             p.pass_start_azimuth,
                                             p.direction,
                                             p.azimuth_at_max
                                      FROM radio_recordings r
                                      LEFT JOIN predict_passes p
                                        ON r.pass_start = p.pass_start
                                      WHERE r.id = ?;");
    $query->bindValue(1, $id);
    $result = $query->execute();
    $this->recording = $result->fetchArray();
  }

  public function deleteById($id) {
    $query = $this->db_conn->prepare("DELETE FROM radio_recordings WHERE id = ?;");
    $query->bindValue(1, $id);
    $query->execute();
  }
}
