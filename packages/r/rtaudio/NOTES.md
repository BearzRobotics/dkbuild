# rtaudio

RtAudio (Gary Scavone, McGill): one C++ class (and a C API) over the platform audio systems. Zrythm 1.0 uses it
for its "ALSA (RtAudio)", "PulseAudio (RtAudio)" and "JACK (RtAudio)" audio backends (meson option `rtaudio`; its
own ALSA backend is compiled out, `#if 0` in src/dsp/engine.c, so ALSA output there goes through RtAudio).

Release 6.0.1 (2023-08, the latest; GitHub thestk/rtaudio, tag archive: the tarball on the McGill site returned an
HTML page when fetched on 2027-01-01). Meson build (upstream ships meson.build, CMake and autotools); meson's
default_library=both, so librtaudio.a is installed too.

Licence: MIT-style (upstream's LICENSE is the MIT text plus a sentence asking, "not a binding provision", that
modifications be sent upstream); recorded as MIT, as Fedora and others do.

Default device: RtAudio's default output/input is the one the chosen backend calls default (PulseAudio's default
sink and source, ALSA's "default" PCM, which reaches PipeWire through pipewire's ALSA config); a program picks
the backend.

## History (newest first)

- 6.0.1 r1 (2027-01-01, the user: music apps; for zrythm): written. Not built.
