# vamp-plugin-bbc

BBC Vamp plugins (BBC Research and Development, Chris Baume and contributors): one library with seven plugins:
Peaks, Energy (RMS, delta, moving average, dip probability, low-energy ratio), Intensity, Rhythm (onset curve,
onsets, onset frequency, rhythm strength, autocorrelation, tempo), Spectral Contrast, Spectral Flux and a
Speech/Music Segmenter (speech and music parts of a broadcast).

Release v1.1 (2014-06-18, the latest tag; GitHub bbcrd/bbc-vamp-plugins; unmaintained since 2016). The full
documentation is a separate PDF on the GitHub releases page, not packaged.

Build: upstream's Makefile.linux and Makefile.inc with two variables given on make's command line (no file edited):
- `CXXFLAGS`: the file sets `-I$(VAMP_SDK_DIR) -fPIC` alone, dropping the build's flags (no optimisation at all);
  given as the build's CXXFLAGS with -fPIC. The SDK headers come from /usr/include.
- `LDFLAGS`: the file links ../vamp-plugin-sdk-2.4/libvamp-sdk.a and sets `-soname=$(PLUGIN)`, but PLUGIN is
  only assigned after that line, so the soname would be empty. Given as the build's LDFLAGS with `-z defs`, the
  library's name as soname, the system's libvamp-sdk.a linked statically and upstream's version script.

Licence: Apache-2.0 (COPYING: "All code here, except where otherwise indicated"; every source file's header except
plugins.cpp, which has none and falls under COPYING).

An AppStream add-on extends `sonic-visualiser` and `org.audacityteam.Audacity3`: Audacity 3 lists the outputs with
one value a feature (LoadVamp.cpp), among them the speech/music segmentation, rhythm onsets and tempo and the energy
averages, which it shows as label tracks. Not `tony`.

Tests (test.toml): the rhythm plugin hears a 120 bpm click track as 120 bpm; the energy plugin's average of a sine of
amplitude 0.5 is 0.35. Run against a plugin built on the workstation with the recipe's command (clang, libc++, musl,
the Vamp SDK from repo/). The package itself is not built.

## History (newest first)

- 1.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
