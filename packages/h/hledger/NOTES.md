# hledger

Plain-text double-entry accounting: hledger (command line), and subpackages hledger-ui (curses-style terminal
interface) and hledger-web (web interface). Each with its manual page, info manual and, for hledger, bash completion.

hledger-web is a local web app run by the user (`hledger-web`, which serves on 127.0.0.1 and opens a browser, or
`--serve`): no service is shipped or enabled (rule 7); `files/README.FenrirOS` says how to run it.

Built with cabal-install, offline, from the hackagedeps store: `files/hackage.lock`, made by `dkbuild hackage-lock` from
`files/cabal.project.freeze`, which is also the build's cabal.project.freeze. Flags: upstream's defaults (no debug or dev
builds; hledger-web with its executable, not library-only).

The freeze for 2.0.3 is our own (Alpine, where the 1.52.4 one came from, was still on 1.52.4): made the way Alpine makes
its freeze, `cabal v2-freeze --shadow-installed-packages` in the unpacked, unpatched 2.0.3 source, with the tree's
ghc 9.14.1-r12 and cabal-install 3.18.2.0-r1 (from the repository, in a scratch root, with gmp r3: the host's older
gmp has BMI2 code, see gmp's recipe) and Hackage's index of 2026-12-28T00:00Z (cabal recorded 2026-12-27T23:35:07Z).
The freeze file's header says the same. Upstream's own stack.yaml (Stackage nightly-2026-11-18, a GHC 9.12 snapshot,
with `compiler: ghc-9.14`) was tried as constraints and does not solve with cabal on 9.14.1 (http-api-data 0.6.3 wants
base < 4.22). As with Alpine's freeze, containers is 0.7 from Hackage, not GHC's 0.8: wizards 1.0.3 wants
containers < 0.8. To redo it for a new release:

    cabal update 'hackage.haskell.org,<date>'
    cabal v2-freeze --shadow-installed-packages     # in the unpacked source
    # drop the active-repositories and index-state lines, add the header
    dkbuild hackage-lock files/cabal.project.freeze

GHC's own loader (Template Haskell and vty-unix's build) cannot read our libtinfo/libncurses/libcurses linker scripts;
the build script's comment says how that is worked around without changing ncurses.

## History (newest first)

- 2.0.3 r1 (2026-12-28): 1.52.4 -> 2.0.3 (the maintainer: take majors where reasonable). Same four packages
  (hledger-lib, hledger, hledger-ui, hledger-web) and the same installed files. New freeze and lock (above). Alpine's
  `update-persistent.patch` (constraints: persistent >= 2.18; allow-newer: persistent:template-haskell) is dropped:
  2.0.3's cabal.project has `allow-newer: aeson, template-haskell` for every package, and the freeze, solved without
  the patch, takes persistent 2.18.1.1. Big moves in the dependencies: brick 3.1, vty 6.7, network 4.0, tls 2.7,
  crypton 2.3, yesod-core 1.7, req 4.0; the set has only been solved, not compiled. The first build (2026-12-29)
  failed in vty-unix with "Error loading shared library -lncursesw": the extra-lib-dirs of cabal.project.local do not
  reach GHC's installed terminfo package, whose `tinfo` was found as /usr/lib/libtinfo.so, a linker script. The build
  now also puts /tmp/ghc-ncurses first in LIBRARY_PATH, which GHC's loader searches before the system's directories.
  (A fix in ghc itself, building terminfo against ncursesw, would also do; it is a GHC rebuild.) Not built.
- 1.52.4 r1: first recipe, on Alpine's freeze for 1.52.4 on GHC 9.14.1 and its persistent 2.18 patch. Not built.
