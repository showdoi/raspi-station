<?php

namespace Lib;

use Config\Config;

class Weather {
  private static $cacheTtlSeconds = 600;

  public static function fetch() {
    $cacheFile = sys_get_temp_dir() . '/noaa-radio-weather-cache.json';

    if (file_exists($cacheFile) && (time() - filemtime($cacheFile)) < self::$cacheTtlSeconds) {
      $cached = json_decode(file_get_contents($cacheFile), true);
      if (is_array($cached) && isset($cached['available'])) {
        return $cached;
      }
    }

    $latitude = Config::BASE_STATION_LAT;
    $longitude = Config::BASE_STATION_LON;
    $url = 'https://api.open-meteo.com/v1/forecast?'
      . http_build_query([
        'latitude' => $latitude,
        'longitude' => $longitude,
        'current' => 'temperature_2m,relative_humidity_2m,wind_speed_10m,wind_direction_10m,pressure_msl',
        'timezone' => 'auto'
      ]);

    $context = stream_context_create([
      'http' => [
        'timeout' => 5,
        'ignore_errors' => true
      ]
    ]);

    $raw = @file_get_contents($url, false, $context);
    $json = $raw ? json_decode($raw, true) : null;

    if (!is_array($json) || !isset($json['current']) || !is_array($json['current'])) {
      return self::unavailable($cacheFile);
    }

    $current = $json['current'];
    $weather = [
      'available' => true,
      'temperature' => isset($current['temperature_2m']) ? round((float)$current['temperature_2m'], 1) : null,
      'humidity' => isset($current['relative_humidity_2m']) ? (int)$current['relative_humidity_2m'] : null,
      'wind_speed' => isset($current['wind_speed_10m']) ? round((float)$current['wind_speed_10m'], 1) : null,
      'wind_direction' => isset($current['wind_direction_10m']) ? (int)$current['wind_direction_10m'] : null,
      'pressure' => isset($current['pressure_msl']) ? round((float)$current['pressure_msl'], 1) : null,
      'updated_at' => time()
    ];

    @file_put_contents($cacheFile, json_encode($weather));
    return $weather;
  }

  private static function unavailable($cacheFile) {
    $weather = [
      'available' => false,
      'temperature' => null,
      'humidity' => null,
      'wind_speed' => null,
      'wind_direction' => null,
      'pressure' => null,
      'updated_at' => time()
    ];

    @file_put_contents($cacheFile, json_encode($weather));
    return $weather;
  }
}
