# libltc

Robin Gareus's library for LTC (Linear/Longitudinal Time Code: SMPTE timecode carried as an audio signal), encoding
and decoding. Release tarball from GitHub (x42/libltc), autotools, configure already generated. Needed by
x42-plugins (mixtri.lv2, the trigger/mixer with an LTC generator).

The check builds upstream's tests/ programs: an encode/decode round trip at 48 kHz and 192 kHz and the decoding of a
recorded sample (tests/timecode.raw), each compared with the expected text.

## History (newest first)

- 1.3.2 r1 (2027-01-01, the user: Ardour plugins; for x42-plugins): written. Not built.
