# guitarix

Guitarix 0.47.0 (2025-08-25, the latest release; GitHub brummer10/guitarix, release asset guitarix2-0.47.0.tar.xz):
a virtual guitar amplifier for JACK. One mono input (the guitar), a stereo output; amps, a rack of effects (over 25
modules), a tuner, impulse-response cabinets, NAM/RTNeural amp models (Neural Amp Modeler files), presets and banks,
MIDI control, a remote-control server found over Avahi or Bluetooth, NSM session support.

Built with its bundled waf 2.0.19 (checked: it runs on Python 3.15, its `imp` use is behind a Python 2 check) and the
Faust-generated C++ that the release ships (no faust needed; the gperf and GResource outputs are the shipped ones too).
The system's zita-convolver 4 and zita-resampler 1 are used (zita-resampler was written for it), not the copies in
src/. NeuralAmpModelerCore (with Eigen and nlohmann/json) and RTNeural (with its Eigen) are in the release tarball and
built from it, as upstream does. Chimera builds the same version with clang/libc++/musl (main/guitarix); its three
patches were compared: the boost_system and ld.bfd ones are done here as seds, the x86 one is not needed (only x86_64).

Packages: `guitarix` (the program, its engine plugins, skins, factory presets, the BestPlugins impulse responses) and
`guitarix-lv2` (the 69 gx_*.lv2 plugins with their X11/cairo GUIs: they use nothing from /usr/share/gx_head, so a host
can have them without the program). guitarix-lv2 ships an AppStream add-on
(files/org.fenriros.lv2.guitarix.metainfo.xml, id org.fenriros.lv2.guitarix) extending `ardour9` (Ardour's desktop
file, from the catalog record) and `org.audacityteam.Audacity`, like calf's and pyin's.

Changes (in the recipe, each with its check):
- Boost.System: the configure checks link `-lboost_system`, which Boost 1.89+ (the tree has 1.91.0) no longer ships.
- `LD=ld.bfd` for the LV2 GUI images (`ld -r -b binary`), which lld refuses without an emulation; hostdep binutils.
- Default ports (below).
- No `--optimization`: it would add `-march=x86-64-v3`/`-march=core2`/`-msse4.2` from the build machine's
  /proc/cpuinfo. Without it waf adds `-O3 -DNDEBUG` (release flags, not CPU ones) to our CFLAGS; NAM adds `-Ofast`.
  The LV2 plugins add `-msse2 -mfpmath=sse` on x86_64, which is the x86-64 baseline.

## Audio on FenrirOS

Guitarix is a JACK client only; here that is PipeWire's libjack (pipewire-devel's jack.pc says 1.9.17, which the
`jack >= 1.9.2` check takes). It calls `jack_client_open` without JackNoStartServer, which with PipeWire's libjack
simply connects to PipeWire: no jackd. Two clients appear: "gx_head_amp" and "gx_head_fx" (their ports are linked to
each other by Guitarix itself).

Upstream connects only what it saved at its last exit (`jack_connections` in its state file, ~/.config/guitarix), so
on a first start nothing is connected and it is silent; JACK clients under PipeWire are not linked by the session
manager either. The recipe adds a default: when nothing is saved, the input goes to the first physical capture port
and the two outputs to the first two physical playback ports (`jack_get_ports(..., JackPortIsPhysical | ...)`).
PipeWire's JACK sorts the ports of the default source and the default sink first (pipewire-jack.c port_compare_func,
checked in 1.6.2), so that is the system's default input (its first channel, e.g. capture_FL or MONO) and output
(FL, FR); under jackd it is system:capture_1 and system:playback_1/2. After the first exit Guitarix saves those
connections by their real port names and uses them from then on (so it stays on that device even if the desktop's
default changes later; the user reconnects in Engine > Jack Ports). If the saved lists are all emptied (the user
disconnected everything), the next start connects the defaults again. Not tested on a running system.

## Desktop entry (guitarix.desktop, from guitarix.desktop.in_nsm since liblo is there)

- Name=guitarix
- GenericName=Mono Amplifier
- Comment=Simple mono amplifier simulation
- Keywords=Audio;Sound;Guitar;Amplifier;Record;Midi;Jack; then `amp;effects;tuner;` appended by the recipe
- Categories=AudioVideo;Audio;X-Jack;Midi;X-MIDI;  Icon=gx_head  X-NSM-Capable=true
- AppStream: org.guitarix.guitarix.metainfo.xml (upstream, launchable guitarix.desktop)

## Licences

- Guitarix's own code: GPL-2.0-or-later (COPYING; README: some parts GPL-3.0-or-later or LGPL-3.0-or-later).
- IR/BestPlugins_Amps and IR/BestPlugins_Bands (installed impulse responses): GPL-2.0-or-later ("BESTPLUGINS MEGA
  PACK", David Fau Casquel), their LICENSE files installed in /usr/share/licenses/guitarix.
- NeuralAmpModelerCore: MIT; RTNeural: BSD-3-Clause; Eigen: MPL-2.0 (the parts used); nlohmann/json: MIT.
- LV2 GUI toolkit xputty: 0BSD; its xdgmime: AFL-2.0 OR LGPL-2.0-or-later.
- RobotoCondensed (fonts/, not installed; fonts-roboto-ttf is a rundep instead): Apache-2.0.
- The upstream metainfo's metadata licence is FSFAP.

## Content packs

None packaged. The impulse responses and factory presets are in the release and installed. Guitarix's "online
presets" are fetched at run time from musical-artifacts.com (each with its own licence); NAM models are shared on
tonehunt.org with per-model licences; neither is a release download with one clear licence.

## History (newest first)

- 0.47.0 r1 (2027-01-01, the user: music apps): written, with zita-resampler. Not built.
