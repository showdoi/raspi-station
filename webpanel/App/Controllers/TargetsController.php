<?php

namespace App\Controllers;

use Lib\View;
use Config\Config;

class TargetsController extends \Lib\Controller {
  public function indexAction($args) {
    $script = Config::NOAA_HOME . '/scripts/tools/radio_targets.py';
    // Pass NOAA_HOME explicitly: php-fpm runs as www-data, whose HOME is not
    // the station user's home, so radio_targets.py would otherwise fail to
    // locate config/settings.yml and return nothing.
    $json = file_exists($script)
      ? shell_exec('NOAA_HOME=' . escapeshellarg(Config::NOAA_HOME) . ' python3 ' . escapeshellarg($script))
      : null;
    $data = json_decode($json ?: '', true);

    $targets = is_array($data) && isset($data['targets']) && is_array($data['targets']) ? $data['targets'] : [];
    $audio_settings = is_array($data) && isset($data['audio']) && is_array($data['audio']) ? $data['audio'] : [];

    $args = array_merge($args, array('targets' => $targets,
                                     'audio_settings' => $audio_settings));

    View::renderTemplate('Targets/index.html', $args);
  }
}
