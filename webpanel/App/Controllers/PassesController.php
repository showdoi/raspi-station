<?php

namespace App\Controllers;

use Lib\View;
use Lib\Weather;

class PassesController extends \Lib\Controller {
  public function indexAction($args) {
    $pass = $this->loadModel('Pass');
    $pass->getList();
    $weather = Weather::fetch();
    $next_pass = $pass->getNextPass();
    $args = array_merge($args, array('pass' => $pass,
                                     'weather' => $weather,
                                     'next_pass' => $next_pass));
    View::renderTemplate('Passes/index.html', $args);
  }
}

?>
