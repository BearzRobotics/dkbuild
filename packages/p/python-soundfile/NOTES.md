# python-soundfile

soundfile (PySoundFile): reads and writes WAV, FLAC, OGG and the other formats of libsndfile into NumPy arrays.
cffi in ABI mode: the build makes `_soundfile.py` from the declarations in soundfile_build.py; nothing is compiled.
Needed by vocalscope (wip/) and by librosa when that is written.

On Linux the wheel upstream publishes carries its own libsndfile (`_soundfile_data`); the sdist does not, so the module
uses the system's `libsndfile`. It looks the library up with `ctypes.util.find_library`, which on musl has no ldconfig
cache and needs a compiler at run time; the install step makes it load `libsndfile.so.1` by name (sed in the recipe,
checked with grep), as python-sounddevice does for PortAudio.

## History (newest first)

- 0.14.0 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
