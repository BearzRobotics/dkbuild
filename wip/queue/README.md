# Queue: recipes written outside the main tree

Recipes for the requested packages that are not part of the world build yet
(`docs/requests.md`, `docs/roadmap.md` "Applications"). dkbuild reads only
`packages/`, so nothing here builds in a world run. When the main tree builds
consistently, a recipe is moved to `packages/<letter>/<name>/`, fetched, built and
fixed there.

- Layout: `wip/queue/packages/<letter>/<name>/package.toml` (+ `patches/`, `files/`),
  as in `packages/`. `profiles`, `upstream.toml` and `keys` are links to the main
  tree's, so the tool can read this directory as a tree.
- Check a recipe: `./zig-out/bin/dkbuild --tree wip/queue check <name>`. (This checks
  the recipe's syntax and fields; it cannot check that the dependencies named in it
  exist in the main tree, nor that it builds.)
- A recipe here has its source checksum from a real download, but nothing else is
  tested: expect first-build fixes. Its header comment says "Not built (queued)".
- Shell fragments follow the same rules as in `packages/` (POSIX sh for dash, linted
  with shellcheck).
- Move with `git mv wip/queue/packages/x/name packages/x/name` and update this file.

## 2026-12-27: moved to packages/ (not built)
bun, bun-bootstrap, rust-nightly: Bun 1.5.0 for rscode (it runs VS Code's extension host on Bun).

## 2026-12-06: moved to packages/ (not built)
ahmia-crawler, ahmia-index, ahmia-site, apache-tika, cgltf, cockpit, elasticsearch, embree, enforza-cockpit, ispc,
libieee1284, lucene, marginalia-search, mitcad, mitcad-cycles, mitcad-occt, net-cpp, nutch, oidn, onionshare,
onionshare-cli, openjdk26, pgvector, privoxy, python3.12, qdrant, quassel, searxng, sqlite-vec, stormcrawler,
tantivy-cli, ufw, xclip, yacy, zookeeper. Older notes below still describe some of them as queued.

Still here, and why:
- skeletons (no buildable recipe yet): akkoma, briar-desktop, diaspora, friendica, jami, jicofo, jitsi-videobridge,
  mailspring, misskey, onlyoffice-desktopeditors, pixelfed, platypus, rocketchat, session-desktop, simplex-chat,
  spacebar-server, tuta, wire-desktop, zulip.
- onnxruntime's repository still answers 404: onnxruntime, calibre, mineru, python-docling-ocr, python-fastembed,
  python-rapidocr, typesense.
- rediwm, xdg-desktop-portal-wlr: held on the user's word (2026-11-29).
- chromium: needs `rustc-dev`, which no recipe provides.
- hakuneko: an untested port to Electron, which does not build yet.

Written so far (2026-11-15; ufw added later):
- pgvector, sqlite-vec.
- Qt 5.15 for Lomiri (KDE's 5.15 branch via Alpine's snapshots and patches; installs in /usr/lib/qt5 beside
  Qt 6): qt5-qtbase (clang mkspec), qt5-qtsvg, qt5-qtdeclarative, qt5-qtxmlpatterns, qt5-qtmultimedia,
  qt5-qtquickcontrols2, qt5-qtgraphicaleffects, qt5-qtwayland, qt5-qttools, qt5-qtsensors. Checked
  (recipe fields, Alpine's patches apply and match their checksums, qtbase's mkspec seds tried on the
  real files); nothing compiled. Still needed for Lomiri from Qt 5: qtfeedback, qtpim/qtcontacts,
  qtlocation, qtquickcontrols (1), qtscript? (to check against each Lomiri component).
- Lomiri: the stack of 85 recipes listed in `lomiri/NOTES.md` (Qt 5, foundation libraries, components, Mir, qtmir, the shell, indicators, settings, keyboard); also the session script and desktop-lomiri, four apps; what is left is repowerd's dinit service, the telephony decision, more apps and branding.
- ufw (the Uncomplicated Firewall, 0.36.2; inert service).

## dosemu2 chain (written 2026-11-15; MOVED to packages/ the same day, fetched, not built; user WANTS it)
Build order: i686-linux-gnu-tools (sh wrappers: clang -target i686, gas --32, ld.bfd -m elf_i386)
-> thunk-gen -> djstub -> dj64dev (also provides djdev64.pc, so the separate djdev64 repo is not
packaged) -> fdpp, comcom64 -> libb64, libsearpc -> dosemu2. Missing: libieee1284 (parallel-port
plugin left out). All UNVERIFIED; expect fix-up rounds (git-describe seds, cross files).

## am (AppMan, 10.7)
Moved to packages/ 2026-11-15 (user request): /usr/bin/am + /usr/bin/appman, modules in
/usr/lib/am/modules, database fetched by AM at run time. (a plain
shell package, no build).

## Proton Mail Bridge (written 2026-11-15; MOVED to packages/ the same day with libfido2, grpc, sentry-native)
Two separate packages (user): proton-bridge (Go core, CLI/noninteractive, `protonmail-bridge`)
and proton-bridge-gui (Qt 6 window; needs new grpc, sentry-native). Also new: libfido2.
Not in desktop-dkde or desktop-dkde-core. Needs a Secret Service (gnome-keyring/KWallet) or
`pass` at run time; nothing enabled. UNVERIFIED; godeps fetch on first `fetch`.

## RediWM 0.2.0 (written 2026-11-29, the user gave the release)
rediwm and xdg-desktop-portal-wlr 0.9.0: checked and fetched (sources and Zig dependencies), not built. The user:
package the login screen with our own dinit service (done: rediwm-dm package, not enabled) and the portal backend; keep
both here until the current problems are done. To try when built: the login screen on vt 7 with elogind and seatd, the
screen lock (PAM `login`), screen sharing through the portal. Left out: upstream's optional wlroots title patch.
Long term (the user): RediWM gets its own ISO; ideally dkde, LXQt, KDE and RediWM each ship their own flavour of the
base ISO.
