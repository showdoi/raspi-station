# Amateur Satellite Receive Targets

The `radio_targets` list in `config/settings.yml` defines ISS and amateur satellite passes recorded by the SDR receiver. This document records the default amateur targets, their nominal downlinks, and the receive-only assumptions used by this station.

## Default targets

| Satellite | TLE name in CelesTrak amateur group | Receive mode | Nominal downlink | Notes |
| --- | --- | --- | --- | --- |
| SO-50 | `SAUDISAT 1C (SO-50)` | FM voice | 436.795 MHz | FM repeater; receive-only configuration. |
| AO-123 | `ASRTU-1 (AO-123)` | FM voice | 435.400 MHz | V/U FM transponder; uplink 145.850 MHz with 67 Hz CTCSS is not configured here. |
| AO-91 | `RADFXSAT (FOX-1B)` | FM voice | 145.960 MHz | Fox-1B FM downlink; AMSAT notes battery/eclipse operating restrictions. |
| AO-7 | `OSCAR 7 (AO-7)` | SSB/CW, USB | 145.950 MHz | Mode B U/v linear transponder downlink range 145.925–145.975 MHz. Mode A 29 MHz downlink is not configured. |
| FO-29 | `JAS-2 (FO-29)` | SSB/CW, USB | 435.850 MHz | Linear transponder downlink range 435.800–435.900 MHz; CW beacon is near 435.795 MHz. |
| AO-73 | `FUNCUBE-1 (AO-73)` | SSB/CW, USB | 145.960 MHz | Linear transponder downlink range 145.950–145.970 MHz. The 145.935 MHz BPSK telemetry beacon is recorded as audio in this phase but is not decoded. |

## Configuration notes

- The Webpanel `/targets` page reads the same `radio_targets` list and shows each target's category, mode, downlink, TLE name, TLE group, minimum elevation, SDR device, gain, offset, and bias-tee setting alongside the audio retention and OGG quality settings.
- `tle_name` must match the first line of the matching TLE entry downloaded from the CelesTrak amateur group.
- `signal_mode: fm_voice` records with FM demodulation; `signal_mode: ssb_cw` records with USB demodulation.
- This station receives only. Uplink frequencies, uplink CTCSS tones, and transmitter settings are intentionally omitted.
- Satellite operating status and transponder schedules can change. Check the latest AMSAT status information before enabling a target.
- To disable a target, remove its `radio_targets` block from `config/settings.yml`; there is no separate enabled/disabled flag in the current schema.

## References

- [AMSAT FM satellites](https://www.amsat.org/live-fm-satellites/)
- [AMSAT linear satellites](https://www.amsat.org/live-linear-satellites/)
- [CelesTrak amateur satellite TLE feed](https://celestrak.org/NORAD/elements/gp.php?GROUP=amateur&FORMAT=tle)
- [FUNcube-1 / AO-73 documentation](https://amsat-uk.org/funcube/funcube-cubesat/)
- [AO-123 FM transponder service announcement](https://www.amsat.se/2025/08/04/ao-123-fm-transponder-to-enter-continuous-service/)
