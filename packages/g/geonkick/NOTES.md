# geonkick

Geonkick (Iurie Nistor): a percussion synthesizer. It synthesizes kicks, snares, hi-hats, claps and other drums (two
oscillators, noise, envelopes, filters, distortion, layers) and plays samples, in kits of up to 16 instruments.
Built here: the standalone program `geonkick` (JACK), the LV2 plugins (the kit `geonkick_lv2.so` and the single
instrument `geonkick_single_lv2.so`, in /usr/lib/lv2/geonkick.lv2) and the VST3 plugin (kit;
/usr/lib/vst3/Geonkick.vst3), the factory presets and kits, the MIME type for .gkick/.gkit presets, icons, the
desktop entry, the man page and the user guide (Markdown).

## Source

Release v3.9.3 (2026-12-22), the latest; GitHub Geonkick-Synthesizer/geonkick (a mirror of
gitlab.com/Geonkick-Synthesizer/geonkick; the tag archive is the same tree Arch builds). The release's assets are
binaries ("basic", a limited edition) and the PDF guide; the source is the tag archive. Its GUI toolkit, Redkite
(same author, GPL-3.0-or-later, X11 + Cairo), is in the tree (src/redkite) and built statically into the programs;
`REDKITE_INSTALL` is forced off by upstream, so nothing of it is installed.

The VST3 plugin needs Steinberg's VST3 SDK (`VST3_SDK_PATH`; without it no VST3 plugin is built). FenrirOS has no
package of it, so it is a source: the v3.8.1_build_84 release tag of steinbergmedia/vst3sdk (the latest; MIT since
3.8.0) and its submodules base, cmake, pluginterfaces and public.sdk at the commits the tag pins (their codeload
tarballs, unpacked into the tag tree in setup). doc, tutorials and vstgui4 are not needed (Geonkick turns off the SDK's
VSTGUI support, plugin examples and hosting examples). The SDK's validator and moduleinfotool are still compiled (the
SDK adds them unconditionally) but not installed (the SDK has no install rules). Arch builds against its vst3sdk
package the same way (`VST3_SDK_PATH=/usr/src/vst3sdk`).

## Decisions

- **libstdc++fs**: the SDK (`link_libraries(stdc++fs pthread dl)` on Linux) and Geonkick (the standalone, both LV2
  plugins, and `-lstdc++ -lstdc++fs` on the VST3 plugin) link libstdc++'s old filesystem library, which libc++ does
  not have (std::filesystem is in libc++ itself). Removed by seds; the Windows lines keep theirs.
- **C flags**: on GNU/Linux the top CMakeLists.txt replaces CMAKE_C_FLAGS by its optimisation flags alone (the C++
  line keeps ours), so the C code (the DSP library) was built without our CFLAGS, -Wall and -fvisibility=hidden. A sed
  keeps what the line before put together.
- **x86-64 baseline**: upstream's optimisation flags on x86_64 are `-O3 -msse -msse2 -mfpmath=sse
  -funsafe-math-optimizations -fno-math-errno -fno-trapping-math -fomit-frame-pointer`: SSE2 is in the baseline; no
  -march, no AVX. Kept as upstream's sound design depends on them.
- Release builds link with `-s` (upstream); dkbuild strips anyway.
- The documentation target (`GKICK_DOCUMENTATION`) needs pdflatex and pandoc to make the PDF; the same guide is in the
  source as Markdown (doc/Geonkick_User_Guide.md with diagram.png), installed in /usr/share/doc/geonkick.
- Not checked, even by syntax: Geonkick's own C/C++ (C++23) and Redkite, with clang 23/libc++ and musl (the host has no
  cairo, X11, sndfile or JACK headers). No glibc-only calls found by grep (execinfo, backtrace, qsort_r, error.h, ...).
  The VST3 SDK sources Geonkick compiles (base, pluginterfaces, public.sdk's component, factory, Linux main and thread
  checker, the validator) pass `clang++ -std=c++17 -march=x86-64 -fsyntax-only`.

## Default audio

The standalone program is a JACK client (`JackNoStartServer`: it never starts jackd); under PipeWire it runs on
pipewire-libs' libjack.so.0. Upstream connects every output pair (the kit's 16 channels and the audition channel) to
the ports named `system:playback_1` and `system:playback_2`, jackd's names for the first sound card. Under PipeWire
those names are not the default device's ports, so upstream would play to nothing there (or, if PipeWire's JACK
answers to those names as aliases, to whichever device has them), and connecting by name is the cause.
patches/jack-physical-ports.patch looks the ports up with `jack_get_ports(..., JACK_DEFAULT_AUDIO_TYPE,
JackPortIsPhysical | JackPortIsInput)` instead and connects to the first two (the first one twice on a mono device),
as guitarix and sfizz_jack do here. PipeWire's libjack lists the default sink's ports first (pipewire-jack
port_compare_func, cf. guitarix/NOTES.md), so Geonkick plays to the desktop's default output; under jackd the first
two physical playback ports are system:playback_1/2, as before (the user, 2027-01-01: apps use the default audio
output). The setup step checks that no "system:playback_" is left. Its MIDI input (`midi_in`) is not connected, as
upstream: the user connects a keyboard or sequencer in qpwgraph or Carla. Not tested on a running system.

The plugins' audio is routed by their host.

## Desktop entry (data/geonkick.desktop, upstream)

Name=Geonkick, GenericName=Percussion Synthesizer, Comment=Synthesizes elements of percussion, Icon=geonkick,
Categories=AudioVideo;Audio;AudioVideoEditing;, MimeType=application/x-geonkick-preset;,
Exec=env UBUNTU_MENUPROXY=0 geonkick %F, Keywords=audio;synth;percussion;drum;music; upstream; the install step
appends drums;kick;synthesizer; (dkde matches desktop Keywords). Icons in hicolor (16 to 128 px and scalable). No
AppStream metainfo upstream.

## AppStream add-on (files/org.fenriros.plugins.Geonkick.metainfo.xml)

Extends `ardour9` (LV2 and VST3 instruments), `carla` (hosts LV2 and VST3) and `lmms` (through its Carla Rack and
Carla Patchbay instruments; the lmms package is built with Carla). Keywords: drums, drum, kick, percussion,
synthesizer, instrument, plugins, lv2, vst, music.

## Content: presets and kits

Nine packs in presets/*.tar(.xz), unpacked at build time by upstream's CMake into /usr/share/geonkick/presets (with
factory.txt, which marks it as the factory presets directory); each keeps its README with its licence:

| Pack | Author | Licence |
|------|--------|---------|
| GeonkickBells | Geonkick | CC0-1.0 |
| HaraldReveryKicks | Harald Revery | CC0-1.0 |
| SPKickPresetsVol1 | Oleh Bardiuk | CC0-1.0 |
| DSoS | Dark Side of Synth | CC-BY-4.0 |
| TimeKit | Iurie (Geonkick) | CC-BY-4.0 |
| ToniLinkTechnoKicks | Toni Link | CC-BY-4.0 |
| UnfaTutorial | Unfa | CC-BY-4.0 |
| DigitalSamba | Bart Brouns | CC-BY-SA-4.0 |
| AVL-Drumkit (16 MB, a kit with samples) | Iurie, from the AVL Drumkits samples | CC-BY-SA-3.0 |

## Licences

- Geonkick and Redkite: GPL-3.0-or-later (LICENSE, src/redkite/LICENSE).
- VST3 SDK 3.8.1 (in the VST3 plugin): MIT (LICENSE.txt, installed as VST3_SDK-LICENSE.txt).
- Presets: CC0-1.0, CC-BY-4.0, CC-BY-SA-4.0, CC-BY-SA-3.0 (above).

## History (newest first)

- 3.9.3 r1 (2027-01-01, the user: Ardour plugins like Sfizz and Geonkick): written. Not built.
