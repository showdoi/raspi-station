#!/usr/bin/env python3

import json
import os
import sys
import yaml


def load_config():
    config_path = os.environ.get(
        'NOAA_HOME', os.path.expanduser('~/.noaa-v2')
    ) + '/config/settings.yml'
    with open(config_path, 'r', encoding='utf-8') as config_file:
        return yaml.safe_load(config_file) or {}


def main():
    config = load_config()
    targets = config.get('radio_targets') or []
    audio = config.get('radio_audio') or {}

    if '--audio-shell' in sys.argv:
        sample_rate = audio.get('sample_rate', 48000)
        retention = audio.get('wav_retention_minutes', 60)
        quality = audio.get('ogg_quality', 3)
        print('RADIO_AUDIO_SAMPLE_RATE={}'.format(sample_rate))
        print('RADIO_AUDIO_RETENTION_MINUTES={}'.format(retention))
        print('RADIO_AUDIO_OGG_QUALITY={}'.format(quality))
        return

    if '--target-lines' in sys.argv:
        for target in targets:
            fields = [
                target.get('category', ''),
                target.get('name', ''),
                target.get('tle_name', ''),
                target.get('tle_file', ''),
                target.get('downlink_freq', ''),
                target.get('signal_mode', ''),
                target.get('min_elevation', ''),
                target.get('sdr_device_id', 0),
                target.get('gain', ''),
                target.get('freq_offset', 0),
                'true' if target.get('bias_tee', False) else 'false'
            ]
            print('|'.join(str(field) for field in fields))
        return

    print(json.dumps({'targets': targets, 'audio': audio}, indent=2))


if __name__ == '__main__':
    main()
