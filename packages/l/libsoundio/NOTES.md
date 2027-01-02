# libsoundio

Andrew Kelley's C library for real-time audio I/O (MIT). Wanted by LMMS's libsoundio output (`WANT_SOUNDIO`).

Version: 2.0.0 is the last release of the C library (the CMake project still says 2.0.0 at the newest tag). The later
tags `2.0.1-5` .. `2.0.1-7` (2024) are releases of the Zig package (build.zig) with a few fixes (PulseAudio latency, a
memory leak, WASAPI); not taken, as they are not versions of the C library. The maintainer may prefer 2.0.1-7.

libsoundio tries its backends in the order JACK, PulseAudio, ALSA, so a program on it that does not choose reaches
PipeWire through libjack. Its devices' defaults are the server's default sink and source.

## History (newest first)

- 2.0.0 r1 (2027-01-01, the user: music apps, for LMMS): written. Not built.
