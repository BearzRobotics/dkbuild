# new-session-manager

New Session Manager (NSM, the LinuxAudio community's continuation of Non Session Manager): saves and restores a
whole music session (which programs run, their files, their connections). Built here:

- `nsmd`: the session daemon, an OSC server that starts, saves and stops the session's clients.
- `jackpatch`: an NSM client that remembers the session's JACK connections and restores them.
- `nsm-proxy` and `nsm-proxy-gui`: run a program without NSM support in a session.
- `nsm-legacy-gui` (linked as `non-session-manager`): the original FLTK interface. RaySession and Agordejo are other
  interfaces to the same nsmd protocol.
- man pages, icons, desktop entries, and the HTML manual and API document in /usr/share/doc/new-session-manager.

Source: release v1.6.1 (2022-10-12), the latest; the tag archive. Licence: GPL-3.0-or-later (COPYING). The manual
and API document (docs/index.html, docs/api/index.html, installed) are made from docs/src, whose LICENSE is
CC-BY-SA-4.0; hence the licence field "GPL-3.0-or-later AND CC-BY-SA-4.0".

## Decisions

- musl has no fts(3), which nsmd uses to list sessions: musl-fts's libfts through LDFLAGS (Alpine does the same).
  meson puts LDFLAGS after the objects, so --as-needed keeps it for nsmd and drops it elsewhere.
- FLTK is the tree's 1.4.5 (upstream targets 1.3; the API used is in both). fluid, from the fltk package, makes
  nsm-proxy-gui's interface at build time.
- **Inert**: nsmd runs only when the user starts it, or when nsm-legacy-gui/RaySession starts it for them. No
  service, no autostart, no session is created.
- Search words added to nsm-legacy-gui's desktop entry; jackpatch's and nsm-proxy's entries are NoDisplay (they are
  for session managers, X-NSM-Capable).
- Checked: `clang++ -fsyntax-only -march=x86-64` passes on nsmd, nsm-proxy, nsm-legacy-gui and their sources
  against liblo 0.36, musl-fts and FLTK 1.4.5's headers, and `clang -fsyntax-only` on jackpatch.c with PipeWire's JACK
  headers, without warnings. nsm-proxy-gui's fluid-made interface was not checked. Nothing was built.

## Security

Unauthenticated OSC can start programs: nsmd's `/nsm/server/add` runs any program on PATH, and `/nsm/server/open`,
`/nsm/server/quit` and the rest act on the user's sessions; nsm-proxy starts the program it is told to. liblo's UDP
server (0.36, the tree's) listens on every interface and cannot bind to one address (it always binds the wildcard
address; its `ip`/`iface` settings choose the multicast interface only), so binding to 127.0.0.1 is not possible
without changing liblo itself.

**Localhost by default (2027-01-02, the maintainer):** patches/local-osc.patch adds src/fenriros_local_osc.h, which
every program that listens includes (nsmd and nsm-legacy-gui through Endpoint.cpp, jackpatch, nsm-proxy,
nsm-proxy-gui). It wraps each OSC method: a message runs its handler only when its source address is this
machine's: loopback (127.0.0.0/8, ::1, and their ::ffff: forms on liblo's dual-stack socket) or an address a socket
can be bound to here (the machine's own LAN address, which a client reaching nsmd by host name sends from). Linux
drops packets from outside that claim a local or loopback source address (martian sources), so a forged source
does not pass. Each method is wrapped rather than one catch-all handler put first, because liblo goes on
dispatching a message whose path holds a pattern (`/nsm/server/ad?`) even after a handler returns 0.
The socket still receives network packets; they are read and dropped.

**Remote sessions** (a client or GUI on another machine, which NSM allows by design): set
`NSM_OSC_ALLOW_REMOTE=1` in the environment of nsmd (and of the clients; nsmd's children inherit it). Upstream has
no flag of its own for this. Only on a trusted network.

Checked: the source test, compiled alone, accepts 127.0.0.1, ::ffff:127.0.0.1, ::1, 127.0.1.1 and this machine's LAN
address (plain and ::ffff:), refuses 8.8.8.8, ::ffff:8.8.8.8, 2001:db8::1 and a non-address, and accepts anything
with NSM_OSC_ALLOW_REMOTE=1. The patched sources pass `clang`/`clang++ -fsyntax-only`. Not tested with a running nsmd.

## Default audio

nsmd makes no sound. jackpatch restores the connections saved in the session, by port name, as saved on the same
machine; it never names system:playback ports on its own. Not tested on a running system.

## History (newest first)

- 1.6.1 r1 (2027-01-01, the user: every plugin for the audio apps): written; OSC from this machine only
  (local-osc.patch, the maintainer, 2027-01-02). Not built.
