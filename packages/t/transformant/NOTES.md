# transformant

Transformant: a stereo formant filter driven by oscillators, with bit crushing and wave shaping. By Igor Zinken
(igorski.nl). CMake, Steinberg's VST3 SDK and VSTGUI. Built here: the VST3 plugin (`/usr/lib/vst3/transformant.vst3`).

## Source

Release 1.1.0 (2026-09-01, the latest tag; GitHub igorski/transformant). Upstream's `setup.sh` clones the VST3 SDK at
`v3.7.11_build_10` with its submodules and builds it; the README says this release needs SDK 3.7.11. The recipe pins
that tag's tree and the submodules the plugin needs, each at the commit the tag records: base 4aa851d, cmake 970594c,
pluginterfaces cf18705, public.sdk 3f20bcb, vstgui4 480b0c8 (VSTGUI 4.13). doc and tutorials are not used. The same SDK
pin is in fogpad, regrader and transformant (all three igorski plugins ask for 3.7.11).

## Build

As upstream's README and build.sh: the SDK is configured and built on its own in `$v/build` (only the libraries the
plugin links, plus the validator), then the plugin is configured with `VST3_SDK_ROOT` and links
`$v/build/lib/Release/lib*.a`. The plugin's CMake install rule copies only the .so to /usr/local/lib/vst3, so the bundle
`build/VST3/Release/transformant.vst3` is copied instead.

## Decisions

- **Formats**: VST3 only. VST2 needs Steinberg's withdrawn VST2 SDK (not distributable); AU is macOS.
- **libc++/musl fixes** (seds with greps in setup): `stdc++fs` is not linked (libc++ has std::filesystem; the SDK and
  the plugin's CMakeLists name libstdc++fs); `<exception>` in the SDK's threadchecker_linux.cpp (std::terminate);
  VSTGUI's finally.h assigns `other.invoke = false` instead of calling the bool (clang 19+ rejects the old line, later
  VSTGUI has the fix).
- **VSTGUI standalone library off** (SMTG_VstGuiSupport.cmake): the SDK turns it on, no plugin uses it, and its Linux
  backend needs gtkmm 3, which FenrirOS does not package. The SDK's hosting examples (editorhost: gtkmm 3 too) and
  plugin examples are off by their options.
- **CPU**: no -march/-m flags upstream or in the SDK (the SDK adds -ffast-math only): x86-64 baseline. Transformant's
  snd.h includes <xmmintrin.h> for its denormal guard (MXCSR), which SSE/SSE2 (baseline) cover.
- **Check**: the SDK's validator runs its conformance tests on the built plugin (no display needed). Not run before:
  nothing was built.
- No standalone program, so no default-audio question.

## AppStream add-on (files/org.fenriros.plugins.Transformant.metainfo.xml)

Extends the hosts that load VST3 effects: `ardour9`, `carla`, `org.rncbc.qtractor`, `org.zrythm.Zrythm` (Gjallar),
`element`, `com.giadamusic.Giada`, `org.audacityteam.Audacity` and `org.audacityteam.Audacity3`. Not `lmms`: VST3 only.

## Checked without a build (2027-01-02)

`clang++ -std=c++17 -fsyntax-only -march=x86-64` (clang 23, musl, libc++) of the plugin's own sources, the SDK's Linux
sources (base, pluginterfaces, public.sdk's sdk/sdk_common, linuxmain) and VSTGUI's Linux unity files against the
repository's X11/XCB/cairo/pango/glib headers, with the seds above applied: no errors (without them,
threadchecker_linux.cpp and finally.h fail). The setup script runs on the unpacked sources (every sed and test passes),
and a host `cmake` configure of the SDK and then the plugin with the recipe's options works against the repository's
-devel files: the build step's targets exist, no `stdc++fs`, no -march/-m flags, the bundle is
`build/VST3/Release/<name>.vst3/Contents/x86_64-linux/<name>.so`. Not checked: compiling with the build root's
toolchain, linking, the validator run.

## Licences

- Transformant: MIT (LICENSE).
- VST3 SDK 3.7.11: dual licence, Steinberg's proprietary VST3 licence or GPL-3.0; the GPL-3.0 option is used
  (LICENSE.txt), so the plugin as built is distributed under GPL-3.0.
- VSTGUI: BSD-3-Clause (vstgui4/LICENSE).
- Installed: LICENSE, VST3_SDK-LICENSE.txt, VSTGUI-LICENSE.

## History (newest first)

- 1.1.0 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
