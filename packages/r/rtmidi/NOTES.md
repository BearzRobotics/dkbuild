# rtmidi

RtMidi (Gary Scavone, McGill): one C++ class (and a C API) for MIDI input and output over the ALSA sequencer and
JACK on Linux. Zrythm 1.0 uses it for its "ALSA MIDI (RtMidi)" and "JACK MIDI (RtMidi)" backends (meson option
`rtmidi`, version >= 5; its own ALSA MIDI backend is compiled out, `#if 0` in src/dsp/engine.c).

Release 6.1.0 (2026-10-15, the latest; GitHub thestk/rtmidi, the release's own tarball). CMake, built twice: shared
(with the tests) and static (librtmidi.a), as yyjson's recipe does.

Licence: MIT-style (MIT text plus a non-binding request to send modifications upstream); recorded as MIT.

Tests (ctest): apinames lists the compiled APIs; cgetmessage and sysexinterleaved need a MIDI loopback and exit 77
(skipped) without one; rtmidi_alsahotplug wraps snd_seq_open and friends with the linker (--wrap) and needs no
device. The hotplug test is also run once as part of the build (target rtmidi_hotplug_check in ALL).

## History (newest first)

- 6.1.0 r1 (2027-01-01, the user: music apps; for zrythm): written. Not built.
