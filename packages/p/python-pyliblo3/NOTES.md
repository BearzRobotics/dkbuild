# python-pyliblo3

pyliblo3: Cython bindings for liblo (Open Sound Control), a maintained fork of pyliblo. Written for Carla: its
carla-control frontend (remote control of a Carla engine over OSC) imports `pyliblo3` (falling back to `liblo`), and
without it that program cannot start. Also installs the send_osc and dump_osc command-line tools.

Version: 0.16.3 (tag v0.16.3, 2025-01), the latest release with a source. PyPI has 0.16.4 (2025-08) and 0.17.0
(2026-10) as wheels only, with no sdist and no git tag (0.17.0 is commit 029b83a03b, "version", untagged): not used
(releases only; a snapshot would need the maintainer's opt-in).

Tests: test/unit.py starts OSC servers on localhost ports (9876 and up) and sends to them. Left out (`!check`): the
build sandbox is offline and whether it has a usable loopback interface was not checked; they can be tried by
removing `!check` and adding `check = 'python3 test/unit.py'` after an install into the build tree.

## History (newest first)

- 0.16.3 r1 (2027-01-01, the user: Carla and qpwgraph; for carla-control): written. Not built.
