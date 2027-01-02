# python-rtmixer

rtmixer: low-latency playback and recording from Python. A C callback (src/rtmixer.c) runs inside PortAudio's audio
thread and talks to Python through lock-free ring buffers, so recording does not drop samples while the Python side is
busy. Friture records through it.

The extension (`_rtmixer`, cffi API mode, abi3) compiles PortAudio's `pa_ringbuffer.c` into itself and includes
`portaudio.h`. Upstream takes them from a git submodule (portaudio at 147dd72, April 2021) that the PyPI sdist leaves
out, although MANIFEST.in names them. The recipe adds PortAudio 19.7.0's release tarball (the one
packages/p/portaudio builds) and copies the four files; they are byte-identical to the submodule commit's (checked
2027-01-01). The extension does not link libportaudio: the stream is opened by python-sounddevice.

## History (newest first)

- 0.1.7 r1 (2027-01-01, the user: voice/singing apps; for friture): written. Not built.
