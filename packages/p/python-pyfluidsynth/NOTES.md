# python-pyfluidsynth

pyfluidsynth: ctypes bindings for FluidSynth (`import fluidsynth`): load SoundFonts, play notes and render samples into
NumPy arrays. Needed by vocalscope (wip/: its piano rendering of transcribed notes) and pretty-midi's `fluidsynth()`.

It looks the library up with `ctypes.util.find_library`, which on musl has no ldconfig cache and needs a compiler at run
time; the setup step makes it load `libfluidsynth.so.3` (FluidSynth 2.x, the `fluidsynth-libs` package) by name (sed in
the recipe, checked with grep), as python-sounddevice does for PortAudio. Upstream's tests (tests/) run in the check:
they render into memory and open no audio driver.

## History (newest first)

- 1.4.0 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
