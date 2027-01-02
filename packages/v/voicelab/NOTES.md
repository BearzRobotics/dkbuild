# voicelab

VoiceLab (David R. Feinberg, McMaster University): automated, reproducible voice analysis for speech and singing
research. Load many recordings at once and, with fixed and saved settings, measure pitch (Praat autocorrelation and
cross-correlation, yin, subharmonics), formants, jitter, shimmer, harmonics-to-noise ratio, cepstral peak prominence,
alpha ratio, LTAS, spectral tilt and shape, energy, speech rate, MFCCs and vocal tract length estimates (formant
dispersion, ΔF, Fitch VTL, formant position); manipulate pitch, formants, duration and intensity (Praat's PSOLA); save
spectrograms, power spectra, the manipulated voices and every result and setting to Excel workbooks. PyQt5 GUI over
praat-parselmouth.

- Version: 2.0.0 (June 2023), the latest release (GitHub release v2.0.0 and PyPI 2.0.0 are the same code). The PyPI
  sdist is used (poetry-core).
- The pins were relaxed (the maintainer's decision, 2027-01-02: "try voicelab with the pins relaxed"). Upstream
  requires Python >=3.9,<=3.11.3, QDarkStyle ==2.8.1, librosa ==0.9.2, openpyxl ==3.0.6, seaborn ==0.11.1. The
  Python bound makes pip refuse to install on 3.15; the exact pins are old versions. install's sed turns them into
  lower bounds. The tree has Python 3.15, numpy 2.5, scipy 1.18, pandas 3.1, scikit-learn 1.9, matplotlib 3.11,
  librosa 1.1.0, openpyxl 3.1.5, seaborn 0.13.2, QDarkStyle 3.2.3, parselmouth 0.4.7 (Praat 6.1.38), PyQt5 5.15.12.
- Written for it: python-seaborn and python-qdarkstyle. Every other dependency was already a recipe.
- Upstream source changes (seds in install, each checked): numpy 2 no longer converts a one-element array to a
  Python scalar (numpy 1.25 warned). Three places broke:
  - MeasureSHRPNode (the subharmonic pitch inside Measure Pitch): with one pitch candidate `compute_shr` returned the
    array `index` as the peak; every subharmonic result became "setting an array element with a sequence".
  - MeasureShimmerNode.end(): `float()` of a row of the (n, 1) PCA array; every file got "Shimmer PCA Failed".
  - MeasureVocalTractEstimatesNode.end(): the same for the formant position (30 files or more).
- Left alone, because they cannot run: MeasureHarmonicsNode.py has a Python 2 `print` statement (never imported:
  commented out in upstream's toolkit __init__), F1F2PlotNode calls `matplotlib.cm.get_cmap` (removed in matplotlib
  3.9; the node is commented out of the function list), MeasureFormantPositionsNode.end() has the same float() as
  above (the node is not in the function list; Vocal Tract Estimates only uses its calculation). MeasurePitchRaptNode
  imports pysptk (not packaged) and is never imported. MeasureSHRPNode uses `np.fix`, deprecated in numpy 2.5 (a
  warning, not an error yet).
- Tried on the build host (2027-01-02, not a package build), Python 3.15 with the repository's numpy, scipy, pandas,
  scikit-learn, openpyxl, a parselmouth 0.4.7 built from its sdist with the system clang, the librosa/numba/llvmlite
  build from python-librosa's notes, matplotlib 3.11.2, seaborn 0.13.2, QDarkStyle 3.2.3 from PyPI, and PyQt5 replaced
  by a do-nothing stand-in (no PyQt5 for musl outside the tree): VoiceLab's own controller (start_processing and
  save_results, what the Start and Save buttons call) ran every function in its list on a generated 150 Hz vowel and
  on 35 generated voices. With the three seds every measurement returns numbers (pitch 150.0 Hz by Praat, 150.0 by
  yin, 149.8 by SHRP; HNR, CPP, formants, jitter, shimmer and their PCA, vocal tract estimates, formant position),
  every manipulation wrote its WAV, the spectrogram and LPC spectrum PNGs were drawn, and voicelab_results.xlsx and
  voicelab_settings.xlsx were written and read back with pandas. The window itself (PyQt5, QDarkStyle through qtpy)
  was NOT run: it needs python-pyqt5, not built yet.
- Sound: the Play button uses Qt Multimedia's QSound (qt5-qtmultimedia, a rundep), which plays on ALSA's or
  PulseAudio's default device: the default output (PipeWire). It records nothing.
- Desktop entry: upstream has none (it ships PyInstaller bundles); files/voicelab.desktop is ours. Icon: upstream's
  only one is a 16x16 favicon.ico, converted to PNG with Pillow at build time. The window sets its icon from a
  relative path ('Voicelab/favicon.ico'), which only works when started from upstream's source tree; the desktop
  file's icon is used instead.
- The wheel carries what poetry puts in the voicelab/ package: tests, its Sphinx docs (with a copy of get-pip.py) and
  the built help pages (about 40 MB). The Help button opens the online manual in the browser.
- No check: upstream's two test modules read CSV files from the author's home directory and recordings not in the
  sdist. test.toml runs Measure Pitch and Measure HNR on a generated tone.
- Licence: MIT.

## History (newest first)

- 2.0.0 r1 (2027-01-02, the maintainer: try voicelab with the pins relaxed): written, with python-seaborn and
  python-qdarkstyle. Not built.
