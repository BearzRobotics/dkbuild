# lingot

LINGOT Is Not a Guitar-Only Tuner: a GTK 3 tuner that shows the frequency and the nearest note of what the
microphone hears, with a gauge of how far off it is. Useful for singing practice (holding a pitch, seeing how
sharp or flat a note is) as well as for tuning instruments. Also installs liblingot (shared and static) with its
headers and lingot.pc.

Built from the release tarball (it has `configure`), with every audio back end: ALSA, JACK (through PipeWire's
libjack, which pipewire-devel's jack.pc describes), PulseAudio (libpulse-simple) and OSS (only kernel headers; no
library). FFTW (single and double precision: configure asks for fftw3 and fftw3f, both in fftw) for the fast
transform. The test program (`lingot_test`) uses CUnit, packaged for it (packages/c/cunit).

Upstream's desktop file (org.nongnu.lingot.desktop) has `Keywords=frequency;note;gauge` and
`Comment=LINGOT Is Not a Guitar-Only Tuner`: nothing a search for "voice" or "singing" matches. Left as upstream
ships it.

## Default audio device (2027-01-01, the user: apps use the system default in and out)

Upstream already uses the system default: a new configuration (lingot-config.c,
`lingot_config_restore_default_values`) picks the ALSA back end with device `default` (then PulseAudio, JACK,
OSS if ALSA is missing). ALSA's `default` is PipeWire's default source here (pipewire's ALSA plug-in and its
99-pipewire-default.conf). Lingot only records; nothing changed.

## History (newest first)

- 1.1.1 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
