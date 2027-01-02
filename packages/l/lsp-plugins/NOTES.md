# lsp-plugins

Linux Studio Plugins (Vladimir Sadovnikov): about 200 plugins (parametric and graphic equalizers, compressors,
multiband dynamics, limiters, gates, expanders, de-esser, delays, impulse reverb, room builder, analyzers, sampler,
trigger...). Wanted as Ardour plugins and as EasyEffects' engine: EasyEffects' equalizer, compressor, limiter, gate,
expander, filter, delay, loudness and multiband effects are LSP's LV2 plugins, loaded by URI
(`http://lsp-plug.in/plugins/lv2/...`).

## What is built

Every format upstream builds on Linux by default, listed in the recipe: LV2 (`/usr/lib/lv2/lsp-plugins.lv2`), VST2
(`/usr/lib/vst/lsp-plugins.vst`), VST3 (`/usr/lib/vst3/lsp-plugins.vst3`), CLAP (`/usr/lib/clap`), LADSPA
(`/usr/lib/ladspa`), GStreamer elements, the JACK standalone programs (`/usr/bin/lsp-plugins-*`) and the launcher
(`lsp-plugins`, the one desktop entry), plus the HTML manual (`/usr/share/doc/lsp-plugins`, needs PHP at build time).
One package, not split per format as Chimera does: the formats share the core libraries in `/usr/lib/lsp-plugins`.

VST2 needs no Steinberg SDK: LSP ships its own ISC-licensed VST2 header (modules/lsp-3rd-party). The other plugin API
headers (LV2 ISC, CLAP MIT, LADSPA LGPL-2.1+, a VST3 C header, PipeWire headers) are in the same module of the
release archive; the build uses them rather than the system's. That is upstream's design, nothing is downloaded.

No static library and no headers: the project installs no library a program links against (the `.so` files are the
plugin cores its own wrappers load). `ARTIFACT_EXPORT_HEADERS` (Chimera sets it) is left at upstream's 0 for that
reason.

The build replaces LDFLAGS with its own (`-r`, partial links with `$(LD)`), so the system's LDFLAGS do not reach it;
CFLAGS/CXXFLAGS do. `LD=ld.lld`: there is no plain `ld` in the build root.

## Audio

The standalone programs and the launcher are JACK clients: PipeWire's libjack here, so they appear in the PipeWire
graph (the `pipewire` feature adds upstream's PipeWire backend too). A standalone effect is an insert: the user
connects it, there is no "default device" to choose.

## Software centre

Desktop entry `lsp-plugins.desktop`: Name=LSP Plugins, Comment=Launcher application for standalone collection of
open source audio processing plugins, Keywords=audio;sound;jackd;lsp-plugins; (upstream). The install appends
effects;equalizer;compressor;limiter;plugins;mixing;. An AppStream add-on (files/org.fenriros.plugins.LSP.metainfo.xml)
extends ardour9 (Ardour's desktop id in the catalog), org.audacityteam.Audacity, com.github.wwmm.easyeffects, lmms and
org.hydrogenmusic.Hydrogen (the last two load LADSPA plugins).

## Licences

LGPL-3.0-or-later (the plugins and libraries), GPL-3.0-or-later (some modules and the VST3 header), plus the bundled
API headers: LGPL-2.1-or-later (LADSPA), ISC (LV2, LSP's VST2 header), MIT (CLAP).

## History (newest first)

- 1.2.38 r1 (2027-01-01, the user: music apps; the full suite for Ardour and other hosts, and EasyEffects' plugins):
  written after Chimera's user/lsp-plugins. Not built.
