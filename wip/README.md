# Work in progress

Recipes being ported that must not build yet (dkbuild only reads packages/).

- chromium: base for native Brave. Chimera lets two post_patch steps use the network (crubit via tools/rust/build_crubit.py, and `cargo build` of tools/crates/gnrt); those crates have to be vendored at fetch time first. Then brave-core on top.
- openjdk21: moved back to packages/ and ported (2026-11-09).
- electron 42.11.18 and code-oss 1.138.0: moved to packages/ (2026-11-11) for their first fetch; Electron 43 and the newest Code - OSS come after these build.

Requested software that is not a recipe yet, and what each needs (2026-11-10):

- metasploit: written (2026-11-10) with the gem store (`gemdeps`).
- frida: its build downloads a prebuilt toolchain and SDK (glibc) from
  build.frida.re; on musl both have to be built from source first
  (releng/deps.py), as a snapshot.
- anki: wip/anki (26.11, 2027-01-01): upstream's OFFLINE_BUILD mode wired to the stores (cargodeps, npmdeps +
  yarnberry for its yarn 4 lock, pydeps for mypy-protobuf) with two small shims (uv, yarn). `check` passes; not
  fetched (fetch only reads packages/) and not built. See wip/anki/NOTES.md, "What remains".
- geogebra: written 2026-11-11 as packages/g/geogebra (Classic 5, Gradle, gradledeps) with apache-ant, jna, javagiac and jogamp for its native parts (musl builds on java.library.path instead of the glibc ones in its Maven jars).
- euro-office: an OnlyOffice fork (~30 repositories; core builds V8 and Qt
  pieces with downloads). A snapshot of its build-tools checkout first.
- brave: written and built (1.99.57), then dropped on 2026-12-27 and moved back to wip/brave: without
  Brave's API keys, a build of our own cannot sync or install web extensions. See wip/brave/NOTES.md.
- pdfium: a gclient checkout like Chromium's (snapshot:electron's approach).
- mattercontrol: no longer builds for Linux (net6.0-windows, WinForms). Options:
  Wine, or the old 1.7.x on Mono (no Mono in the tree).

From the IT list (2026-11-10):

- openkiosk: an application directory (codeberg.org/openkiosk_mirror/openkiosk_src,
  no tags: pin a commit) placed into the Firefox source tree, plus
  openkiosk-core-changes.patch from openkiosk_build, built with
  --enable-application=openkiosk. It tracks mozilla-release, the branch our
  firefox recipe builds: derive the recipe from firefox's.
- rustdesk (client): the desktop app is Flutter, whose SDK ships only glibc
  builds (the older Sciter UI needs a prebuilt glibc library). rustdesk-server
  (hbbs/hbbr) is written.
- bitwarden desktop: Electron (waits on electron). The official server
  needs Microsoft SQL Server; vaultwarden is written and the Bitwarden apps
  work with it.
- keepass2: a .NET Framework WinForms program, on Linux only through Mono (not
  in the tree; Alpine packages mono for musl). KeePassXC is written.

From the education list (2026-11-11). Written: GCompris, Tux Paint (+stamps),
Tux Math, Tux Typing, BamBam, KAlgebra, KmPlot, Qalculate!, Stellarium, KStars,
Kalzium, FreeCAD, KLettres, Parley, Kiten, Klavaro, Marble, KGeography; games
0 A.D., DOSBox Staging, Prism Launcher (Minecraft). Not yet:

- phet: written as phet-simulations (packages/, 127 simulations). Was: PhET's HTML5 simulations are single files
  (phet.colorado.edu/sims/html/<sim>/<version>/<sim>_all.html, CC-BY-4.0, all
  languages inside). A recipe with one source per simulation, pinned by
  version, an index page and a desktop entry that opens it in the browser.
  Needs the list of simulations and their current versions first.
- scratch: written as scratch-desktop (packages/; on the system Electron, media
  library as a scratch-media snapshot).
- gdevelop: written 2026-11-11 as packages/g/gdevelop (5.6.287 on the system Electron; libGD.js from source with emscripten 6.0.3; GitHub npm dependencies as sources).
- childsplay: dead since 2013, Python 2 and pygame 1; GCompris covers its
  activities. Not planned.
- gbrainy: C# on Mono (GTK#); waits on Mono, like KeePass 2.

Optional features the early, minimal recipes still leave out (from a sweep
against Chimera's templates, 2026-11-11; the desktop-critical ones are done):

- Done 2026-11-11: curl (HTTP/3, c-ares, brotli, LDAP, GSSAPI), elfutils
  debuginfod (+ libmicrohttpd), gtk4 colord/sysprof/iso-codes (GTK 4.24 has no
  ffmpeg backend any more; libtiff is required there now), gtk+3 iso-codes,
  avahi-ui (avahi's GTK and Python parts, split out because of the cups cycle).
- PAM in cups, heimdal, kbd, qemu, samba, shadow: deliberately off (login
  stays shadow-based); revisit only if a feature needs it.
- gnutls: unbound (DANE). libgit2: libssh2, heimdal. rsync: acl. re2,
  libpsl, icu extras. frei0r, mlt, openimageio: opencv. sane-backends:
  libgphoto2, v4l-utils. wine: samba (NTLM). (Done 2026-11-11: lcms2 with TIFF
  and its utilities, libwebp-tools, transmission's Qt client.)
- PipeWire: libmysofa, libcamera, ROC (no recipes yet). LDAC (ldacbt) and
  WebRTC echo cancelling (webrtc-audio-processing) were added 2026-11-11.
- android-tools: adb's mDNS discovery is on (2026-11-11): the
  `cargolock=<dir>` option vendors from the Cargo.lock a recipe keeps in
  files/ (made once with cargo generate-lockfile, then pinned).

Git snapshots from the package request (github.com/BearzRobotics/dkbuild/issues/1,
2027-01-01), complete recipes pinned to the HEAD commit; each waits for the
maintainer to opt it in (no tags or releases upstream):

- vocalscope: singing analysis (pitch, singing-to-MIDI, piano rendering; GTK4).
  Also blocked on python-librosa, which needs numba and llvmlite, and llvmlite
  builds only against LLVM 22 (the tree has 23). See wip/vocalscope/NOTES.md.
- vocaliscope: real-time vowel/formant/pitch visualizer, a Vite web app served
  to the browser on 127.0.0.1 by its launcher (Japanese interface).
- tonetwistplugs: written 2027-01-02 (batch 5); held for the licence: no LICENSE file, only "GPL-2.0 license" SPDX headers, while it compiles in GPL-3.0-or-later zita-resampler. StompTuner (same author, same headers) ships a GPL-3.0-or-later LICENSE; a LICENSE file from upstream would settle it.
