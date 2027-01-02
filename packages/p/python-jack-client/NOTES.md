# python-jack-client

JACK-Client (Matthias Geier, spatialaudio/jackclient-python): Python bindings for the JACK API, cffi in ABI mode
(the build makes `_jack.py` from the declarations in jack_build.py; nothing is compiled). Written for RaySession
(its jackpatch and sooperlooper clients, `import jack`); Patchance and other Python JACK tools use it too.
Licence: MIT. Source: the 0.5.7 sdist from PyPI (the latest release).

- The module looks libjack up with `ctypes.util.find_library("jack")`, which on musl has no ldconfig cache and
  needs a compiler at run time. The install step makes it open `libjack.so.0` by name (a sed, checked with grep), as
  python-sounddevice does for PortAudio. On FenrirOS that is PipeWire's libjack (pipewire-libs, /usr/lib), so a
  Python JACK client talks to PipeWire without jackd.
- numpy is an optional extra upstream (`JACK-Client[NumPy]`: buffers as arrays); not in rundeps: RaySession does not
  use it.
- setuptools-scm is listed in the build requirements, but the version comes from `jack.__version__`.

## History (newest first)

- 0.5.7 r1 (2027-01-01, the user: every plugin for the audio apps): written, for RaySession. Not built.
