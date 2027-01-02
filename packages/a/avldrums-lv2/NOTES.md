# avldrums-lv2

avldrums.lv2 (Robin Gareus, x42): a drum sample player for the AVLinux drum kits by Glen MacArthur: Black Pearl and
Red Zeppelin (rock kits), Blonde Bop and Blonde Bop HotRod (jazz kits) and Buskman's Holiday (percussion), each as a
stereo plugin and (apart from the percussion) a multi-out plugin with a separate output per drum: nine LV2 plugins in
one bundle, with an OpenGL GUI showing the kit (click to play). General MIDI drum mapping.

## Source

Release 0.7.6 (the latest tag, v0.7.6), the GitHub tag archive, about 101 MB: it carries the five SF2 kits
(146 MB unpacked; installed in the bundle beside the plugin, as upstream does). robtk, x42's GUI toolkit, is a git
submodule, empty in the tag archive: the second source is robtk at the commit v0.7.6 pins (c6c3ade3), moved into
place in setup as the bpftool recipe does with libbpf.

No source changes.

## Decisions

- The plugin is built with its bundled, trimmed fluidsynth (2.1.0, library only, compiled in with hidden symbols so
  the plugin is self-contained: fluidsynth/README), as upstream intends; packages/f/fluidsynth is not used.
- `avldrums_VERSION=0.7.6`: without .git upstream falls back to "LV2", which gives LV2 version 0.0; install checks
  the minorVersion (1804) arrived.
- CPU flags: `OPTIMIZATIONS` replaces upstream's `-msse -msse2 -mfpmath=sse -O3` (our CFLAGS decide); the math flags
  are kept, as in the x42-plugins recipe. STRIP=true: the packager strips (the SF2 files are not ELF: strip leaves
  them).
- No standalone program (upstream has none for this plugin), no desktop entry, no test suite.
- One package, plugin and kits together: the plugin is useless without them and they are only in this layout for it.

## Default audio

An LV2 plugin only: its host routes its audio.

## AppStream add-on (files/org.fenriros.plugins.avldrums.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (through its Carla instruments), `org.zrythm.Zrythm` (Gjallar loads LV2) and
`org.rncbc.qtractor`. Not Audacity: an instrument.

## Checked

In a scratch copy on the host, with robtk at the pinned commit, against a sysroot made of the repository's -devel
packages: `make` built avldrums.so (clang, musl), the TTL files (nine plugins, minorVersion 1804) and copied the
kits; the OpenGL GUI compiled, only its link failed (sysroot library paths). Not checked: the GUI link, anything at
run time (the plugin needs a worker, so not ffmpeg's lv2 filter; test.toml uses Carla's plugin scanner).

## Licences

- Plugin and robtk: GPL-2.0-or-later (COPYING, robtk/COPYING). pugl (robtk/pugl): ISC.
- fluidsynth (bundled): LGPL-2.1-or-later.
- The kits (sf2/README, installed as kits.README): CC-BY-SA 3.0 "with the following exception": share-alike applies
  to the samples and derived sample libraries, while music made with them "can be licensed freely"; a modified
  library must be distributed under a different name. We distribute them unmodified (as modified by x42 for the
  plugin, which the README records), with the README for attribution. Free to redistribute; reported here, not a
  question for the maintainer beyond noting the exception (license field: CC-BY-SA-3.0).

## History (newest first)

- 0.7.6 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
