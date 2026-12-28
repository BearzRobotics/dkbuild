# flamegraph

flamegraph (requested 2026-12-12): Brendan Gregg's FlameGraph scripts: stackcollapse-*.pl turn the output of perf, DTrace, bpftrace, gdb... into
folded stacks and flamegraph.pl draws the SVG (`perf script | stackcollapse-perf.pl | flamegraph.pl > out.svg`). Perl and awk scripts, CDDL-1.0.
The version is the upstream master commit 41fee1f9 (2024-10-20): upstream has one tag, v1.0 (2017), long before the scripts people use today, so this
tracks the commit on purpose (like msedit and thefuck). The scripts keep their names (`flamegraph.pl`, `stackcollapse-perf.pl`, ...), in /usr/bin.
Not installed: stackcollapse-xdebug.php (needs php), the test and record scripts, the demos and the example data. stackcollapse-chrome-tracing.py needs
python and is installed; the package does not depend on it, because every other script runs with perl or awk alone.
perf (the `perf` package here) is built without libperl, which these scripts do not need: they read the text of `perf script`.

## History (newest first)

- 1.0_git20241020 r2 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`,
  `#!/usr/bin/python`) name python3 after install, followed by a check that none is left. FenrirOS installs python3
  only; dktest on the test machine found /usr/bin/stackcollapse-chrome-tracing.py (#!/usr/bin/python). Not built.
