<?php

namespace App\Controllers;

use Lib\View;
use Config\Config;

class RecordingsController extends \Lib\Controller {
  public function indexAction($args) {
    $recording = $this->loadModel('Recording');
    $total_pages = $recording->totalPages(Config::CAPTURES_PER_PAGE);

    $page_number = 1;
    if (array_key_exists('page_no', $args) and $args['page_no'] > 0) $page_number = $args['page_no'];
    if ($page_number > $total_pages) $page_number = $total_pages;

    $recording->getList($page_number, Config::CAPTURES_PER_PAGE);
    $args = array_merge($args, array('recording' => $recording,
                                     'cur_page' => $page_number,
                                     'page_count' => $total_pages));

    View::renderTemplate('Recordings/index.html', $args);
  }

  public function showAction($args) {
    $recording = $this->loadModel('Recording');
    if (array_key_exists('id', $args) and $args['id'] > 0) {
      $recording->getDetails($args['id']);
    }

    $args = array_merge($args, array('recording' => $recording));
    View::renderTemplate('Recordings/show.html', $args);
  }
}
