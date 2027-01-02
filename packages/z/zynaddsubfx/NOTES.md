# zynaddsubfx

ZynAddSubFX (Nasca Octavian Paul, Mark McCurry and others): a software synthesizer with three engines (ADDsynth,
SUBsynth, PADsynth), effects, microtonal tunings, and about 1300 instruments in its banks. Built here: the standalone
program `zynaddsubfx` with the classic FLTK editor (`zynaddsubfx-ext-gui`), the instrument as an LV2 plugin (with
the editor as its external UI) and a VST2 plugin (no editor: with the FLTK GUI upstream builds the VST without one),
a DSSI plugin, its seven effects (AlienWah, Chorus, Distortion, DynamicFilter, Echo, Phaser, Reverb) as LV2 and VST2
plugins, the banks and example songs (/usr/share/zynaddsubfx), the banks as LV2 presets
(/usr/lib/lv2/ZynAddSubFX.lv2presets), the man page, bash completion, icons and desktop entries.

## Source

Release 3.0.6 (2022-01-22), the latest; the release tarball from SourceForge, which is the tag's tree with its
submodules filled in (DPF, rtosc, the instruments). The GitHub tag archive has them empty. Upstream has worked on
master since (C++20, Windows fixes) without a release.

Bundled and built in, as upstream does: rtosc (OSC library, same authors; no rtosc package, Arch patches the build to
use a system one), DPF (the plugin framework, a 2021 commit; VST2 through its own VeSTige header, no Steinberg SDK),
TLSF (the real-time allocator).

## Patches and source changes

- **patches/mxml4.patch**: upstream commit f57e0ce3a5 ("Support MXML4, if available", 2025-01-12), as it is. 3.0.6
  was written for Mini-XML 2/3; FenrirOS has Mini-XML 4 (packages/m/mxml), whose API differs (options objects,
  declaration and directive nodes). The commit looks for mxml4.pc first and keeps the 3 code under #if; it also updates
  MessageTest and PluginTest, which compare saved XML. Applies with an offset.
- **patches/fltk-1.4.patch**: upstream commit 3d73a99acf ("Fix missing FL include", 2025-10-22), rebased onto 3.0.6.
  With FLTK 1.4 (packages/f/fltk is 1.4.5), `fl_open_display()` is declared in <FL/platform.H>, which MasterUI.fl did
  not include: the editor fails to compile. The commit also moves MicrotonalUI off `Fl_Input_::position()`, deprecated
  in 1.4.4.
- **patches/jack-autoconnect-audio-ports.patch** (ours): the JACK auto-connection asks for physical input ports of
  *audio* type (upstream asks for any type, so the list can hold MIDI playback ports, to which an audio port cannot
  be connected: silence) and connects both channels to the one port of a mono device (upstream asserts there are two
  and aborts).
- setup seds (each with a comment and a check): <cstdlib> in MsgParsing.cpp and <pthread.h> in OssEngine.h (libc++
  and musl do not bring them in transitively); the allocator alignment (next); default audio (below).
- **Allocator alignment**: ZynAddSubFX builds note objects with placement new in TLSF blocks, which TLSF aligns to 8
  bytes. libc++'s std::function is 16-byte aligned (libstdc++'s is 8), so clang's aligned SSE stores into a
  PortamentoRealtime fault: found by KitTest (testPortamentoOnPlayingLegato) crashing in a scratch build on the host, a
  backtrace showed `movaps` to an address that was 8 mod 16. The synth would crash the same way when portamento starts.
  `alloc_mem` now asks TLSF for `alignof(std::max_align_t)` (16) alignment with `tlsf_memalign`. Not fixed upstream
  (master still calls tlsf_malloc); glibc/libstdc++ builds do not see it.

## Decisions

- **GUI**: the classic FLTK editor (GuiModule=fltk; FLTK is packaged). NTK is not packaged; Zyn-Fusion (zest, the
  newer UI) is a separate snapshot-only project with its own recipe to come. When zyn-fusion is written, the GUI can be
  switched to zest (`-DGuiModule=zest`, and the plugin then embeds its UI).
- Backends built: JACK (PipeWire's libjack), ALSA, PortAudio, sndio, OSS (musl has sys/soundcard.h), NSM (liblo);
  DSSI. LASH is not: it is dead upstream and not packaged (NSM replaces it). Doxygen API docs are not built.
- CPU flags: upstream's release flags are `-O3 -ffast-math -fomit-frame-pointer -msse -msse2 -mfpmath=sse` (SSE2 is in
  the x86-64 baseline), and `-std=c++11`; the -march options (BuildForAMD_X86_64, BuildForCore2_X86_64) are off by
  default and stay off. Our CFLAGS/CXXFLAGS come first (CMAKE_CXX_FLAGS).
- `HAVE_ASYNC` is detected as 0 with libc++ (the probe reads ATOMIC_INT_LOCK_FREE without <atomic>); nothing in 3.0.6
  uses the define.
- Tests: the whole ctest suite but PortChecker (a Ruby script that starts the synth and probes its OSC ports over UDP;
  upstream issue 173 calls it broken, Arch drops it too).
- Bash completion: upstream installs it with a script that has no `#!` line, run by CMake directly, so it may not run;
  the install step installs the file itself as well.
- The OSS launcher is not installed: FenrirOS kernels have no OSS emulation (CONFIG_SND_OSSEMUL is off), so it would
  start a synth that makes no sound. The OSS backend stays in the program (`-O oss` with osspd or a patched kernel).
- Man page: made from doc/zynaddsubfx.1.txt with asciidoctor (upstream's `make man` in doc/).

## Default audio

The standalone program outputs to JACK by default (upstream's choice when JACK is found; under PipeWire that is
pipewire-libs' libjack.so.0, no jackd) and reads MIDI from ALSA's sequencer. Upstream connects its outputs only with
`-a`/`--auto-connect`, so `zynaddsubfx` and the "ZynAddSubFX - Jack" launcher start silent until the user wires the
ports. Nio::autoConnect now defaults to true (the user, 2027-01-01: apps use the default audio output; the option
`-a` is still accepted and does nothing more). The connection goes to the first two physical audio playback ports
(patch above); PipeWire's libjack lists the default sink's ports first (pipewire-jack port_compare_func, cf.
guitarix/NOTES.md), so the synth plays on the desktop's default output. Only outputs are connected: MIDI inputs are
left for the user (qpwgraph, Carla), as upstream. The multi-channel JACK launcher (jack-multi) never auto-connects
(upstream; its 32 outputs are meant to be routed). The ALSA launcher (`-O alsa`) opened `hw:0`, the first card's raw
device, which bypasses PipeWire and fails while PipeWire holds it; it now opens `default` (PipeWire), and
`ALSA_DEVICE` still overrides it. Not tested on a running system.

The plugins' audio is routed by their host.

## Desktop entries (upstream)

zynaddsubfx-jack.desktop ("ZynAddSubFX - Jack", `zynaddsubfx -I jack -O jack`), zynaddsubfx-jack-multi.desktop
and zynaddsubfx-alsa.desktop (`-I alsa -O alsa`), Icon=zynaddsubfx (pixmaps and, added here, hicolor scalable),
Categories=AudioVideo;Audio;. Keywords upstream: audio;sound;jack|alsa;midi;synth;synthesizer; the install step appends
music;instrument;keyboard;. No AppStream metainfo upstream.

## AppStream add-on (files/org.fenriros.plugins.ZynAddSubFX.metainfo.xml)

Extends `ardour9`, `carla`, `lmms` (through its Carla instruments; LMMS also has its own older ZynAddSubFX plugin),
`org.zrythm.Zrythm` (Gjallar loads LV2) and `org.rncbc.qtractor` (LV2, DSSI). Not Audacity: the instrument is what it
is for (the effects are LV2 effects Audacity could load, but the add-on is offered with the instrument hosts).

## Checked

In a scratch copy on the host, with the sysroot made of the repository's -devel packages and Mini-XML 4.0.7 built
there: the whole tree with the patches and seds compiles with clang/libc++/musl without the GUI and links, and ctest
passes (52 of 52, PortChecker left out; before the allocator fix KitTest crashed). The FLTK editor: FLUID 1.4.5 (built
in scratch) converts all .fl files, and the generated code and the UI sources pass `clang++ -fsyntax-only
-march=x86-64` against FLTK 1.4.5's headers (MasterUI needed patches/fltk-1.4.patch). Not checked: CMake finding the
installed FLTK 1.4 (FindFLTK and `fltk-config --ldflags`), the link of the editor, the DSSI plugin (dssi.h was not in
the sysroot), anything at run time with sound.

## Licences

- ZynAddSubFX: GPL-2.0-or-later (COPYING). The instrument banks are distributed with it under the same terms.
- rtosc: MIT (rtosc/LICENSE). DPF: ISC (DPF/LICENSE); its VeSTige header: GPL-2.0-or-later. TLSF: BSD-3-Clause
  (tlsf/README.md).

## History (newest first)

- 3.0.6 r1 (2027-01-01, the user: every plugin for the audio apps): written. Not built.
