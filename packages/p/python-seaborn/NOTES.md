# python-seaborn

seaborn: statistical data visualization over matplotlib and pandas (distribution, regression, categorical and
matrix plots, colour palettes, themes). Written for VoiceLab (packages/v/voicelab), which imports it for its
spectrogram and spectrum figures.

- Version: 0.13.2, the newest release on PyPI (January 2024); its sdist is used (flit_core). It needs numpy >=1.20,
  pandas >=1.2 and matplotlib >=3.4 (tree: numpy 2.5, pandas 3.1, matplotlib 3.11).
- scipy (upstream's `stats` extra) is a rundep: kernel density estimates, regression confidence intervals and
  clustermap use it. The other half of that extra, statsmodels (only for `lowess=True` and `robust=True` fits in
  regplot/lmplot, which raise a clear error without it), is not packaged; nothing in the tree needs it yet.
- Bundled code, with its licences installed beside seaborn's (licences/): appdirs (MIT), husl (MIT), parts of
  numpydoc (BSD), packaging (BSD/Apache-2.0) and scipy (BSD).
- check runs test_palettes, test_rcmod and test_utils (a few minutes); the whole suite takes over an hour. Tests that
  download example datasets skip themselves without a network.
- Tried on the build host (2027-01-02, not a package build), with the repository's numpy 2.5.5, pandas 3.1.2 and
  scipy 1.18.1 and matplotlib 3.11.2 from PyPI, the tests one module at a time: test_palettes, test_utils,
  test_rcmod, test_statistics, test_matrix, test_axisgrid, test_regression, test_algorithms, test_miscplot,
  test_objects, tests/_stats and tests/_marks passed; test_relational, test_distributions and tests/_core passed
  but for six tests, all in the tests, none in seaborn: two log-scale comparisons differ in the last bit
  (10.000000000000002 against 10), one uses np.VisibleDeprecationWarning (gone from numpy's namespace since 2.0), one
  matches matplotlib's old rcParams error text, and two work around a matplotlib 3.7 bug that is since fixed
  (`get_tick_params()["labelleft"]` for the x axis). About 1,560 tests passed. test_base.py is not collected by
  pytest 9 (a mark on a fixture); test_categorical did not finish in 20 minutes on a loaded
  machine. VoiceLab's plots drew with it.
- Licence: BSD-3-Clause.

## History (newest first)

- 0.13.2 r1 (2027-01-02, the maintainer: try voicelab with the pins relaxed): written, for VoiceLab. Not built.
