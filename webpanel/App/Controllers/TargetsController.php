<?php

namespace App\Controllers;

use Lib\View;
use Config\Config;

class TargetsController extends \Lib\Controller {
  public function indexAction($args) {
    $script = Config::NOAA_HOME . '/scripts/tools/radio_targets.py';
    $json = file_exists($script) ? shell_exec('python3 ' . escapeshellarg($script)) : null;
    $data = json_decode($json ?: '', true);

    $targets = is_array($data) && isset($data['targets']) && is_array($data['targets']) ? $data['targets'] : [];
    $audio_settings = is_array($data) && isset($data['audio']) && is_array($data['audio']) ? $data['audio'] : [];

    $args = array_merge($args, array('targets' => $targets,
                                     'audio_settings' => $audio_settings));

    View::renderTemplate('Targets/index.html', $args);
  }
}
