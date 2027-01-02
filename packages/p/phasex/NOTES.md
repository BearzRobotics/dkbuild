# phasex

PHASEX ("Phase Harmonic Advanced Synthesis EXperiment", William Weston): a standalone JACK/ALSA synthesizer built on
phase modulation: four oscillators that modulate each other's phase, wave, FM and AM, two LFOs, a filter with
envelope, chorus and delay, an arpeggiator-like sequencing of oscillators, MIDI maps, and a patch bank with 29
patches and sampled waveforms. GTK 2 interface with its own dark and light themes. Built here: `phasex`,
`phasex-convert-patch`, the data in /usr/share/phasex (patches, samples, MIDI map, help, pixmaps, themes), icons
and the desktop entry.

## Source

Release 0.14.97 (tag `0.14.97`, 2013-01-13), the latest; GitHub's tag archive (no configure: `autoreconf -fi`).
The repository's default branch is `v0.14.97` (the same code plus later small fixes); no later release.

## Source changes (setup, each with a check)

- configure.ac, CPU flags: configure takes the GCC version from `$CC -v`, which clang does not print; with no
  version it picks `-mtune=i686 -march=i386` (as for GCC < 4.2), otherwise `-mtune=generic`, in the default
  (`--enable-arch` not given) branch. Both emptied, as Debian's 02-gcc_flags.patch does: our CFLAGS decide (configure
  already drops its own -march and -O when CFLAGS has them). `-m$ARCH_BITS` removed from the optimisation flags
  (Debian too). ARCH_BITS is still found with `file $(which true)` (hence the hostdeps) and passed as
  `-DARCH_BITS=`, which src/timekeeping.c uses; the setup checks it is 64.
- src/jack.c: `jack_port_rename_handler()` returned `int`, but JACK's JackPortRenameCallback returns `void`; clang
  16+ rejects the incompatible function pointer (error found by the syntax check below). Debian's
  05-Correct-callback-return-type.patch, as a perl edit.
- src/alsa_pcm.c, default audio: with the ALSA driver and no device set, phasex opened the first hardware device
  from its card scan (`hw:N,M`). Changed to the ALSA `default` device (PipeWire here). Both places (playback, and
  capture when inputs are on) use the same device string.

## Decisions

- LASH: dead upstream, not packaged: `--without-lash`.
- Other Debian patches: format-security (04) is already upstream in this release; -lX11 for gold (03) is not needed
  (configure adds -lX11); not installing the desktop entry (11) is not wanted here (desktop-file-utils is a
  hostdep); renaming the icons (12): instead the installed desktop entry's `Icon=` (a file path into
  /usr/share/phasex) is set to `phasex-icon`, the name the hicolor icons are installed under.
- The GTK engine theme (`nodoka`) is optional at run time: without it phasex loads its theme's gtkrc alone.
- Search words appended to the desktop entry (upstream has no Keywords).
- `scripts/version-sh` reads the version from `git describe` and falls back to the `phasex-version` file; the setup
  checks configure got 0.14.97.

## Default audio

The default driver is JACK (`DEFAULT_AUDIO_DRIVER` in phasex.h), PipeWire's libjack here (jackd is never
started). `jack_autoconnect` is on by default: the two outputs go to the first two ports from
`jack_get_ports(..., JackPortIsPhysical | JackPortIsInput)` (PipeWire lists the default output first), the two inputs
from the first two physical capture ports; no `system:*` names. MIDI is the ALSA sequencer ("default"). With
`-A alsa` the ALSA PCM device is now "default" unless one is given (change above). Not tested on a running system.

## Checked

Every C file passes `clang -fsyntax-only -march=x86-64` (clang 23, `-std=gnu99` and the -D flags configure adds)
against the repository's gtk+2, glib, alsa-lib, pipewire (JACK) and libsamplerate headers after the jack.c change
(before it: the one callback error); lash.c is not built (`--without-lash`). The setup's source changes were run on a
scratch copy (all checks pass) and `autoreconf -fi` succeeded there. Not checked: configure (the host sysroot lacked
part of GTK's pkg-config chain), linking, anything at run time.

## Licences

- Code and audio samples: GPL-3.0-or-later (LICENSE, GPL-3.0.txt).
- Patches: public domain (LICENSE).
- The PHASEX logo and knob images: the author's, "All Rights Reserved", with permission to distribute them with free
  and open source software and to use the logo for PHASEX built from the author's source, including distribution
  packages with local patches (LicenseRef-phasex-artwork; LICENSE, installed). Debian ships them in main. The
  maintainer accepted these terms as they are (2027-01-02).

## History (newest first)

- 0.14.97 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
