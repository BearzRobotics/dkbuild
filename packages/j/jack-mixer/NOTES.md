# jack-mixer

jack_mixer: a mixing desk for JACK. Input channels (mono or stereo) with faders, balance, mute, solo and meters
(peak and K-meter), output channels that take a selectable mix, a monitor output, MIDI control of every fader
(learn), and NSM session support (RaySession, nsm-legacy-gui). GTK 3 window in Python (PyGObject, pycairo) over a C
engine (a Cython module, `jack_mixer._jack_mixer`). Also `jack_mix_box`, a headless mixer whose input volumes are
set by MIDI CC. Licence: GPL-2.0-or-later (COPYING).

Source: release-19 (2024-07-13), the latest; the release's tarball (jack_mixer-19.tar.xz, sha256 as upstream's
.sha256sum). Upstream's homepage is rdio.space/jackmixer.

## Decisions

- src/_jack_mixer.c, the Cython output the tarball ships (Cython 3.0.10), is deleted in setup so the tree's Cython
  (python-cython 3.3) makes it again for the tree's Python (3.15): generated code from 2024 need not compile
  against CPython internals two versions later. Checked in setup (the header line before, the file gone after) and
  after the build (build/src/_jack_mixer.c).
- `-Dcheck-py-modules=false`: that configure check imports gi, cairo and platformdirs, which are run-time
  dependencies (rundeps), not build ones.
- platformdirs is "strongly recommended" upstream (it keeps the preferences): in rundeps.
- The man pages are in the tarball already (docs/*.1); rst2man is not needed.
- Upstream installs a RaySession client template in /etc/xdg/raysession/client_templates/35_jackmixer (kept:
  RaySession reads it there, and it is inert data).
- The postinstall script byte-compiles the module with the DESTDIR prefix stripped (compileall stripdir), so the
  .pyc name /usr paths; it skips gtk-update-icon-cache when DESTDIR is set.
- Checked: `clang -march=x86-64 -fsyntax-only -Wall` passes without warnings on jack_mixer.c, log.c, scale.c and
  jack_mix_box.c against PipeWire's JACK and glib 2.90 headers. The Cython module was not generated here (no Cython on
  this host). Nothing was built.

## Default audio

A JACK client (`jack_client_open` without JackNoStartServer; under PipeWire, PipeWire's libjack). Upstream connects no
port itself. patches/default-output.patch (the maintainer, 2027-01-02: outputs only) adds
`output_channel_connect_default_playback()` to the engine (src/jack_mixer.c, declared in jack_mixer.h, exposed to
Python as `OutputChannel.connect_default_playback()` in _jack_mixer.pxd/.pyx): when neither of an output channel's
ports is connected yet, it connects them to the first two physical playback ports found with `jack_get_ports(...,
JackPortIsPhysical | JackPortIsInput)`, left to the first, right to the second (a mono channel to both; the first port
alone on a mono device). PipeWire's libjack lists the default sink's ports first, so this is the desktop's default
output; under jackd, system:playback_1/2.

- jack_mixer (app.py): the `Monitor` output, right after it is made, unless the mixer runs in an NSM session
  (RaySession, nsmd), which restores the session's own connections. Output channels the user adds are not connected.
- jack_mix_box: its `MAIN` output, right after it is made.
- Inputs (channel inputs, MIDI) are never connected: the user connects programs or a microphone in a patchbay.

The setup step checks the physical-playback lookup, that no capture lookup exists, and the three call sites.
Checked: the patched C files pass `clang -fsyntax-only -Wall -Wextra` without warnings and app.py compiles; the
Cython binding was not compiled here (no Cython on the host). Not tested on a running system.

## History (newest first)

- 19 r1 (2027-01-01, the user: every plugin for the audio apps): written, with default-output.patch (outputs only,
  the maintainer, 2027-01-02). Not built.
