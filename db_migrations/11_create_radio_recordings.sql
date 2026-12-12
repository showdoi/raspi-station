CREATE TABLE IF NOT EXISTS radio_recordings (
    id integer primary key autoincrement,
    pass_start integer,
    target_category text not null default 'amateur',
    satellite_name text not null,
    signal_mode text not null,
    downlink_freq real,
    audio_path text,
    raw_audio_path text,
    wav_expires_at integer,
    spectrogram_path text,
    audio_duration_sec integer,
    sample_rate integer,
    gain real,
    device_id integer,
    sstv_image_path text,
    cw_text text,
    decoder_status text not null default 'pending',
    decoder_message text,
    created_at integer,
    updated_at integer,
    foreign key(pass_start) references predict_passes(pass_start)
);

CREATE INDEX IF NOT EXISTS idx_radio_recordings_pass_start
ON radio_recordings(pass_start);
