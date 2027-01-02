# python-sounddevice

sounddevice: Python bindings for PortAudio (cffi in ABI mode: the build makes `_sounddevice.py` from the declarations in
sounddevice_build.py; nothing is compiled). Needed by friture (through python-rtmixer) and dream-voicetraining.

On Linux upstream ships no PortAudio of its own (the `_sounddevice_data` package with a bundled library is only made
for macOS and Windows), so the module uses the system's `portaudio`. It looks the library up with
`ctypes.util.find_library`, which on musl has no ldconfig cache and needs a compiler at run time; the install step
makes it load `libportaudio.so.2` by name (sed in the recipe, checked with grep).

numpy is an optional extra upstream (`sounddevice[numpy]`: the `InputStream`/`OutputStream`/`rec()`/`play()` API that
takes arrays); it is in rundeps because the array API is what its users here (friture, dream-voicetraining) use.

## History (newest first)

- 0.5.6 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
