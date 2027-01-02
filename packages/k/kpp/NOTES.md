# kpp

Kapitonov Plugins Pack (Oleg Kapitonov): guitar effects written in Faust.

- **tubeAmp** (LV2 only): a tube amp emulator (preamp, tone stack, power amp with sag, cabinet by convolution) whose
  sound is set by profile files (`*.tapf`; four come with it: American Clean, American Vintage, British Crunch,
  Modern Metal), with a Cairo/XCB editor.
- **Bluedream** (Tube Screamer style booster), **Distruction** (distortion), **Fuzz**, each with an editor;
  **Deadgate** (noise gate), **Octaver**, **Single2Humbucker** (single-coil to humbucker pickup), without.
- All but tubeAmp also as LADSPA (`/usr/lib/ladspa/kpp_*.so`). LV2 URIs: `https://faustlv2.bitbucket.io/kpp_<name>`.

Unmaintained since 2020, but complete. tubeAmp Designer (the profile editor, a Qt program in a separate repository)
is not packaged here.

## Source

Tag 1.2.1 (2020-05-25, the latest release; GitHub olegkapitonov/Kapitonov-Plugins-Pack); its release assets are
binaries. No submodules, nothing downloaded at build time. The DSP is compiled from the `.dsp` files at build time by
the `faust` package (2.95.5) with its `lv2.cpp` and `ladspa.cpp` architecture files; tubeAmp has its own C++ around
the Faust class. Arch builds this release against the same Faust.

## Decisions

- **link_language: 'cpp'** for the LV2 DSP libraries (sed in LV2/meson.build): six of them have no sources of their
  own, only the objects of a static library made from faust's generated C++. Meson does not count generated sources
  of extracted objects when it picks the linker (build.py, `process_compilers`: `classify_all_sources(o.srclist, [])`)
  and falls back to the C driver, so libc++ is not linked and `-Wl,--no-undefined` fails. Arch works round it with
  `LDFLAGS+=-lstdc++ -lm`.
- **`-cn @BASENAME@` for the LADSPA plugins** (sed in LADSPA/meson.build): without a class name, faust's ladspa.cpp
  takes the label and the unique ID from the default class name `mydsp`, so all six LADSPA plugins had the label
  "mydsp" and ID 273 and a host could tell them apart by file only. The LV2 generator already passes `-cn`. Upstream
  fixed this after the release by shipping a modified copy of a 2019 ladspa.cpp (PR #26, which Arch applies); faust
  2.95's own ladspa.cpp already takes the name and author from the DSP's metadata, so the class name is all that is
  missing. Labels are now `kpp_bluedream`, `kpp_deadgate`, `kpp_distruction`, `kpp_fuzz`, `kpp_octaver`,
  `kpp_single2humbucker` (distinct IDs 438, 678, 575, 539, -125, 547 from faust's hash).
- Features named on the command line (`-Dlv2=enabled -Dladspa=enabled -Dgui=enabled`) instead of meson's `auto`.
- CPU flags: none are set upstream; `kpp_tubeamp.h` uses SSE's MXCSR for denormals, which x86-64 always has.
- No standalone program: no default-audio question.

## AppStream add-on (files/org.fenriros.plugins.KPP.metainfo.xml)

Extends the hosts that load its effects: `ardour9`, `carla`, `lmms` (through Carla), `org.rncbc.qtractor`,
`org.zrythm.Zrythm` (Gjallar), `element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity` (LV2) and
`org.audacityteam.Audacity3` (LV2, LADSPA).

## Tests

No suite upstream (`!check`). test.toml runs the fuzz through ffmpeg's lv2 and ladspa filters.

## Not checked

The host has no LV2, zita, xcb-util or boost headers, and Faust's generated C++ exists only at build time, so nothing
was compiled. Not checked: whether faust 2.95's lv2.cpp output still matches the hand-written `.ttl` port lists
(Arch builds this combination; its check runs lv2lint on all but tubeAmp).

## Licences

GPL-3.0-or-later (LICENSE.txt; the .dsp files declare GPLv3). The Faust architecture code inlined into the plugins
carries GRAME's architecture exception (any licence for the larger work), so the plugins are GPL-3.0-or-later.

## History (newest first)

- 1.2.1 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
