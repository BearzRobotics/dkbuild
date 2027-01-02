# dktest: testing the installed packages

`dktest` (packages/d/dktest) tests the packages installed on a FenrirOS system: generic checks made from each package's file list,
and the tests each recipe keeps in its `test.toml`. Its manual page, `packages/d/dktest/files/dktest.1.md` (`dkman dktest` on a
system), describes the command, the test file format and the profiles. This page is for writing tests in this repository.

## Where tests live

A recipe's tests are in `packages/<letter>/<name>/test.toml`, beside `package.toml` (SPEC.md 5.10). They are not part of the
package: the `dktest` recipe has the option `recipetests`, which lays every recipe's test file into its build at
`/dkbuild/tests/<name>.toml`. A new or changed test therefore rebuilds `dktest` only, never the package it tests. The world bumps
dktest's release like any other.

The file runs when the package of the recipe's name is installed. When the programs are in a subpackage, say so with
`package = "NAME"` at the top (llvm: `package = "llvm-clang"`).

## Trying tests before they are packaged

```sh
dktest --recipes ~/dkbuild --lint                  # every test.toml parses and has the right keys
dktest --recipes ~/dkbuild --no-generic -v NAME    # run one recipe's tests, against what is installed here
```

`dkbuild check` does not read test files; `dktest --lint` does, and the dktest build runs it on all of them.

## Writing a test

- Test what a user relies on: that the program runs and does its main job on a small input. One to five tests per package.
  `--version` alone proves little; a compression round trip or a compiled hello world proves the libraries, the plugins and the
  data files too.
- A test runs as an ordinary user in an empty directory that is its HOME. It must not need the network, a display, a running
  service or root. Work on files: a file system image made with `truncate`, a git repository, a key in `$PWD`. When something
  is really needed, say so: `needs = ["pkg"]` for another package, `root = true`, or `exit 77` from the test when the system does
  not offer it (no modules for the running kernel).
- Make the output exact and short, and check it with `expect`. Use `contains` or `matches` when the output has a version or a date
  in it.
- Name the test after what it shows (`"zstd and xz archives"`), not after the command.
- The `run` text is sh, written as a TOML string: `\n` and `\\` are escapes there. A TOML literal string (`'...'`, or `'''...'''`
  for several lines) needs none.

## Audio software

A test has no sound card, no PipeWire, JACK or PulseAudio server and no display, so audio programs render into files
instead of speakers, and the test measures the file: a pitch, a length, samples that are not all zero.

- Input: a sine from ffmpeg (`ffmpeg -v error -f lavfi -i sine=frequency=220:duration=1 a.wav`, `needs = ["ffmpeg"]`), a
  WAV header written with `printf` and silence from `head -c N /dev/zero`, or Python's `wave` module. A MIDI file of one
  note fits in one `printf` (fluidsynth's test.toml has it).
- Synthesizers and soundfonts: `fluidsynth -ni -q -T raw -F out.raw -r 44100 FONT.sf2 c.mid` writes raw samples; silence
  is all zero bytes, so `tr -d '\000' < out.raw | wc -c` above a small number shows it played.
- LV2 plugins: ffmpeg's `lv2` filter loads the plugin and runs its DSP over a sine, and `volumedetect` says whether
  sound came out (`-af 'lv2=p=URI,volumedetect' -f null -`; a `:` in the URI is written `\:`). It gives plugins the URID
  map, options and atom ports most suites ask for, but no worker: a plugin that needs one (Dragonfly's hall, guitarix's
  amp) is checked with `lv2ls` or `carla-discovery-native lv2 BUNDLE`. lilv's `lv2apply` gives no host features at all,
  so it runs only the simplest plugins. One simple effect per plugin suite.
- Analysis: `vamp-simple-host` (vamp-plugin-sdk) runs a Vamp plugin on a WAV, `aubiopitch` and `praat --run script.praat`
  print the pitch; check a sine's pitch with `matches`, as a range, not an exact number.
- ALSA's `null` device records silence and discards playback without a card (`arecord -D null`, `aplay -D null`);
  `aplay -L` lists the configured devices without opening them. PipeWire's `spa-resample` resamples a file.
- Qt programs start with `QT_QPA_PLATFORM=offscreen`: `--version`, `--help`, or an export to a file (MuseScore to PDF or
  MIDI) works without a display.
- Data packages (soundfonts, song packs, drumkits) are tested by the program that reads them, with `needs` naming it.

## On images

`dkbuild image --test` runs dktest over an image's finished root before it is packed, and a failure stops the image
(docs/custom-images.md). A test that uses a program from another package says so with `needs`, or a small image
without that package fails it: zstd's test needed `cmp` (diffutils), found by the first `--test` run.

## What it has found already

The first run on the build server found:

- `expr` and `factor` (coreutils, linked statically) and `gdb` (through the installed libgmp.so.10) die with SIGILL on the server's
  CPU: the gmp installed there is 6.3.0-r2, built without fat binaries for a newer CPU. gmp r3 has them; the server's own packages
  were not upgraded yet.
- fuse's `/usr/bin/mount.fuse` points at `mount.fuse3`, which is not installed.
- scripts of libpsl, llvm (`scan-view`) and perf name `python`, which FenrirOS does not install (only `python3`); `xorriso-tcltk`
  needs `wish` (tk), `xkeystone` (xrandr) needs `nickle`.
- `dkinitramfs --list` failed for a user who is not root: a program both the program list and a hook ask for was copied twice.

The first run on the test machine (2026-12-28, 1610 packages, 2253 checks) found 8 failures:

- fuse's `/usr/bin/mount.fuse` pointed at `mount.fuse3` beside it; meson installs that in /usr/sbin (fuse r5).
- `/usr/lib/libncurses++w.so` in ncurses-devel led to a library in ncurses-cxx, which nothing installed with it
  (ncurses r6: ncurses-cxx is `with_main`, so ncurses-devel depends on it).
- scripts naming `python`: libpsl r7, lttng-ust r3, perf 7.4 and pyside6 r4 point them at python3 after install. llvm's
  `scan-view` waits for llvm's next rebuild: a release bump of llvm alone would rebuild it and what builds against it.
- xrandr's `xkeystone` needs nickle: nickle is packaged, and xkeystone is in xrandr-keystone, which depends on it (r3).

The generic checks added on 2026-12-30 (main Perl and Python modules load; shell scripts exec paths that are there;
`--headers`, opt in, compiles each installed header on its own) found on the build server: python-uharfbuzz built for
python3.14, setools' `setoolsgui` without PyQt6, and lilv's Python binding opening `liblilv-0.so`, which only lilv-devel
installs.

dktest itself called apk without `--no-network`, so every query tried to refresh the repository indexes (dktest r2).
