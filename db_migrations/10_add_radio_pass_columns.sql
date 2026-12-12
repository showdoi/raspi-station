ALTER TABLE predict_passes
ADD COLUMN target_category text not null default 'weather';

ALTER TABLE predict_passes
ADD COLUMN signal_mode text;

ALTER TABLE predict_passes
ADD COLUMN downlink_freq real;
