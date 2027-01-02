# raysession

RaySession (houston4444): a session manager for audio programs. It saves and restores a whole session (which
programs run, their files, their JACK and ALSA MIDI connections, snapshots with git), speaks the NSM protocol (NSM
clients such as jack-mixer, Carla, Ardour, seq66 work in it) and has its own patchbay (HoustonPatchbay, shared with
Patchance). Pieces: `raysession` (the window), `ray-daemon` (the session server, started by the window or alone),
`ray_control` (command line), helper clients (ray-jackpatch, ray-alsapatch, ray-proxy, ray-network, sooperlooper_nsm)
and session and client templates. Python 3 on Qt 6 (PyQt6 through qtpy). No compiled code.

Source: release v0.18.0 (2026-04-11), the latest (the tag v1.0.0-alpha.1 is a pre-release); the release's
`-source.tar.gz` asset, which has the HoustonPatchbay submodule in it (the tag archive has an empty directory).
Licence: GPL-2.0-or-later (COPYING; HoustonPatchbay's LICENSE is GPL-2.0 too).


Bundled fonts (no licence texts in the tarball; their licences are in the licence field): the Ubuntu fonts
(Ubuntu-R, Ubuntu-C; Ubuntu Font Licence 1.0) in resources/fonts, compiled into the Qt resources, Roboto and Roboto
Condensed (Apache-2.0) in the "Yellow Boards" patchbay theme, DejaVu Sans Mono (Bitstream Vera licence with DejaVu's
public-domain changes) in the "Terminal" theme. The maintainer may want their licence texts installed (or the
themes pointed at fonts-roboto-ttf and a DejaVu package).

## Dependencies

Checked against INSTALL.md and the imports: PyQt6 (with QtSvg), qt6-qtsvg, qtpy, JACK-Client (`import jack`),
pyliblo3 (or liblo), pyalsa (recommended: ALSA MIDI in the patchbay and ray-alsapatch), git (recommended: snapshots),
bash (its shell scripts), the Roboto font (upstream's package list: the themes ask for Roboto; Ubuntu is bundled). Written for it: python-qtpy, python-jack-client, python-pyalsa. The `xdg`
module it imports is its own (src/shared/xdg.py), not pyxdg. python-dbus is used only by ray-jack_config_script and
ray-jack_checker_daemon, which reconfigure jackd through its D-Bus service (no use with PipeWire): not a dependency.

## Decisions

- Qt 6 (`QT_VERSION=6`, upstream's default); the tools by their FenrirOS names on the make line: pyuic6
  (python-pyqt6), /usr/lib/qt6/libexec/rcc (qt6-qtbase), lrelease6 (qt6-qttools). Without them the Makefiles guess
  `lrelease-qt6`, which does not exist here, and the translations would silently be missing (the rule ignores
  errors); the build step checks the .qm files.
- The install's four links in /usr/bin (ray-jack_checker_daemon, ray-jack_config_script, ray-pulse2jack, ray_git)
  were made with a target inside DESTDIR; they are made again to /usr/share/raysession/src/bin (checked with
  readlink).
- The Makefile byte-compiles the installed code inside $pkgdir; those .pyc would name the build directory. They are
  removed (Python compiles in memory when it cannot write the cache).
- Factory client templates go to /etc/xdg/raysession/client_templates (upstream's place, for packagers to add
  templates); bash completion for ray_control.
- **Inert**: ray-daemon runs only when the user starts RaySession (or ray_control). No service, no autostart.

## Security

Unauthenticated OSC can start programs: ray-daemon's OSC (`/ray/session/add_executable`, opening sessions, client
templates, session scripts) starts programs and runs scripts for whoever sends it. pyliblo3 servers use liblo's UDP
server (0.36, the tree's), which listens on every interface and cannot be bound to one address (liblo always binds
the wildcard address), so binding to 127.0.0.1 is not possible without changing liblo.

**Localhost by default (2027-01-02, the maintainer):** patches/local-osc.patch adds `local_only()` to
src/shared/osclib/funcs.py and registers every OSC method through it: BunServer.add_method (ray-daemon, the GUI,
the patchbay daemon, ray-jackpatch, ray-alsapatch, the NSM client helpers, sooperlooper_nsm), ray_control's
OscServer and the GUI's NSM client (NSMThread, whose @make_method methods pyliblo3 registers through add_method
too). A message runs its method only when its source is this machine: loopback (127.0.0.0/8, ::1, and ::ffff: forms)
or an address a socket can be bound to here (the LAN address RaySession hands out in its URLs; a result is kept 5 s).
Linux drops packets from outside that claim a local or loopback source (martian sources). Each method is wrapped
rather than one catch-all handler put first, because liblo goes on dispatching a message whose path holds a pattern
even after a handler returns 0. The wrapper passes the same arguments pyliblo3 would and holds bound methods weakly,
as pyliblo3 does. src/shared/tcp_tester.py (two Server subclasses) is imported by nothing and left alone.

**Network sessions** (ray-network, a daemon on another machine driven from this one) need messages from the other
machine: set `RAY_OSC_ALLOW_REMOTE=1` in the environment of RaySession on both machines. Upstream has no switch of
its own. Only on a trusted network.

Checked: the patched files compile (`python3 -m py_compile`); `local_only` and the source test, run alone with a
stand-in Address, accept 127.0.0.1, ::ffff:127.0.0.1, ::1, this machine's LAN address (plain and ::ffff:), refuse
8.8.8.8, 2001:db8::1 and a non-address, pass the right number of arguments to methods taking 2 or 4, and let
everything in with RAY_OSC_ALLOW_REMOTE=1. Not tested with a running RaySession.

## Default audio

RaySession makes no sound. It restores the connections a session saved, by port name.
The clients of a new session use their own defaults (jack-mixer, jalv: their
NOTES.md). Not tested on a running system.

## History (newest first)

- 0.18.0 r1 (2027-01-01, the user: every plugin for the audio apps): written, with python-qtpy, python-jack-client
  and python-pyalsa; OSC from this machine only (local-osc.patch, the maintainer, 2027-01-02). Not built.
