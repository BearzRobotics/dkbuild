# audacity

Audacity 4 (Qt 6), libraries from the system where there is one (no Conan downloads), no
update check or crash reporting.
Its dependency tool (muse_deps) downloads prebuilt libraries or sources while CMake configures ("Could not resolve
hostname", expat). EXTDEPS_OVERRIDE_ALL=SYSTEM takes the system's libraries. The code-only dependencies (and
vst3sdk and sbsms, which are not packaged) are built from the pinned sources below.
r4 (2026-12-18): MUSE_ENABLE_UNIT_TESTS=Off; with it on, muse_deps fetches GoogleTest's source (offline builds; tests are not run anyway).

AU4_BUILD_MODE=release (r10): upstream's default mode is "dev" (development and nightly builds): the program then
calls itself "Audacity4Development", reports the release channel "unstable" and builds the TestFlow test module in.
A stable release is built with "release" (upstream's CI for stable builds, buildscripts/ci/*/ci_build.cmake), which
also leaves TestFlow out. The update check stays off (audacity_has_updates_check=Off).

## History (newest first)

- 4.0.2 r10 (2027-01-01, found by dktest's test: `--long-version` said "Channel: unstable"): AU4_BUILD_MODE=release;
  header moved to this file. Not built.
