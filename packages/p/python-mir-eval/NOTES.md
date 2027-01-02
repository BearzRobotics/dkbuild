# python-mir-eval

mir_eval: the reference implementations of the MIR evaluation metrics (melody/pitch accuracy, onsets, beats, chords,
note transcription, separation). Pure Python. Needed by vocalscope (wip/: its `benchmark` and scientific evaluation
commands). matplotlib (the `display` extra, plotting) is optional upstream and not a rundep; python-matplotlib is
installed separately where wanted.

The sdist has the tests but not their reference data (tests/data/): no check; test.toml runs the melody metrics.

## History (newest first)

- 0.8.2 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
