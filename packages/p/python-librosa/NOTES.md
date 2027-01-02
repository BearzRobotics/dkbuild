# python-librosa

librosa: audio and music analysis in Python: loading and resampling, STFT/CQT/mel spectrograms, pitch (pyin, yin),
onsets, beats and tempo, chroma and MFCC features, effects (time stretch, pitch shift), and plots (librosa.display).
Needed by vocalscope (packages/v/vocalscope) and, per docs/audio-plugins.md, voicelab.

- Version: 1.1.0, the newest release on PyPI; its sdist is used (setuptools). It needs Python >=3.13 (tree: 3.15),
  numpy >=2.3, scipy >=1.15, scikit-learn >=1.7, numba >=0.61 and the rest of the rundeps; all are packaged.
- The chain: librosa -> numba 0.68.1 -> llvmlite 0.50.0 -> LLVM 22 (llvm22, build-time only), because llvmlite does
  not build against the tree's LLVM 23 (see python-llvmlite's NOTES.md). The maintainer approved packaging an LLVM 22
  for this (2027-01-02).
- librosa 1.x no longer uses audioread: it reads files with soundfile (libsndfile) only, so python-audioread and its
  standard-aifc/standard-sunau backports were not written.
- matplotlib (upstream's `display` extra) is a rundep, for librosa.display. The optional resamplers resampy
  (`res_type='kaiser_best'`) and samplerate (`'sinc_best'` …) are not packaged; the default `soxr_hq` (python-soxr) and
  scipy's methods work without them.
- Numba's cache: librosa's jitted functions use `cache=True`. The install directory is not writable for users, so
  numba keeps the cache in ~/.cache/numba (checked on the build host with a read-only copy).
- Tests: most of upstream's tests need audio from a separate data repository (not in the sdist), downloaded
  example files, or the `rng` fixtures of a conftest.py the sdist does not ship. check runs the seven modules that
  need none of these (test_convert, test_notation, test_intervals, test_beat, test_filters, test_exceptions,
  test_failures: about 2800 tests, two minutes), with `-o addopts=` because pyproject.toml's pytest options name the
  pytest-mpl plugin.
- Tried on the build host (2027-01-02, not a package build), offline, with this llvmlite/numba build and the
  repository's scipy, scikit-learn and numpy: those seven modules passed (2791 tests), and the test.toml test printed
  220 Hz for pyin and yin. The whole suite (display tests left out): 7467 passed; every failure and error was a
  missing data file, the missing conftest fixtures, no network, or resampy/matplotlib not installed there.
- Licence: ISC.

## History (newest first)

- 1.1.0 r1 (2027-01-02, the maintainer: an LLVM 22 for llvmlite): written. Not built.
