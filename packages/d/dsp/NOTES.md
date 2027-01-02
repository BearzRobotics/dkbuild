# dsp

dsp (Michael Barbour, bmc0): an audio processing program with an interactive mode. It reads files (libsndfile,
ffmpeg), a signal generator or a sound card, runs a chain of effects (biquad equalizers and filters, gain, crossfeed,
matrix upmixing, delay, FIR and zita-convolver convolution, resampling, dither, Hilbert transform, LADSPA plugins
through `ladspa_host`, ...) and writes to files or plays. The same effects are also a LADSPA plugin,
`/usr/lib/ladspa/ladspa_dsp.so`, configured by files in `~/.config/ladspa_dsp` or `/etc/ladspa_dsp`, meant for
putting an effects chain into ALSA or PipeWire/PulseAudio (README "LADSPA frontend"). Upstream's own `configure`
(sh) and a GNU makefile.

## Source

Release v2.0 (2025-04-15, the latest tag; GitHub bmc0/dsp). Nothing is downloaded at build time.

## Decisions

- **Every optional part on**: sndfile, ffmpeg input, fftw3 (resample, fir, fir_p, hilbert), zita-convolver, ALSA,
  libao, PulseAudio (libpulse-simple; PipeWire's pulse server), and the LADSPA host effect (libltdl). The setup
  checks that configure found each of them, so a missing -devel fails the build instead of dropping a feature.
- **libmad: off**, upstream's default ("since libsndfile has mpeg audio support now"); MP3 also reads through
  ffmpeg (dsp's fallback input after sndfile).
- **CPU flags**: none in upstream's files; the build's CFLAGS follow upstream's `-Os -std=gnu99`.
- **No AppStream add-on**: the LADSPA plugin exports nothing until the user writes a configuration file naming an
  effects chain, so offering it on a host's page would mislead. No desktop file: a command-line program.
- **Tests**: upstream has none (`!check`). test.toml lowers a sine by 6 dB with `dsp`, and runs the LADSPA frontend
  with a configuration file in the test's directory (LADSPA_DSP_CONFIG_PATH) through ladspa-sdk's `applyplugin`.

## Default audio output

With no `-o`, or `-o default`, dsp tries its output types in the order pulse, alsa, ao (codec.c
`fallback_output_codecs`): PulseAudio's default sink (the device NULL; PipeWire's pulse server), else ALSA
"default". Both are the system's default output, so nothing is changed. Input from a sound card is only what the user
names (`-t alsa default`, `-t pulse default`).

## Checked without a build (2027-01-02)

`clang -std=gnu99 -fsyntax-only -march=x86-64` (clang 23, musl) of every .c file with all HAVE_* options on, and of
the LADSPA frontend's files with its defines, against the -devel headers from repo/ (and zita-convolver 4.0.3's
header from its tarball, as zita-convolver is not in repo/ yet); zita_convolver.cpp with `clang++ -std=gnu++11`: no
errors. mp3.c was not checked (libmad is off). Not checked: linking, running.

## Licences

ISC (LICENSE).

## History (newest first)

- 2.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
