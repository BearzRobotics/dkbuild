# Major releases taken before the world rebuild (December 2026)

Status: 2026-12-28. What moved to a new major release before the world rebuild began, what was held back and why, and
what was left alone. The list of candidates is `dkbuild upstream` from 2026-12-25 (166 recipes it flagged as having a
possible new major version; many turned out not to be); the choices were made with the maintainer on 2026-12-25 and 26.
Each recipe's own `NOTES.md` (or its header, for recipes not moved to NOTES.md yet) has the detail for that package.

Built so far: **21 of 83** moved recipes are in the repository at their new version. None of the others has
failed; the world has not reached them yet (2026-12-28).

## Taken first: the core libraries and ffmpeg

These change the most dependents, so they went in before the world restarted, to rebuild everything once.
Commits `5d14b03b` and `f8c9372b`.

| Package | From | To | Built |
|---|---|---|---|
| elogind | 255.17 | 257.16 | yes |
| ffmpeg | 8.1.3 | 9.1 | not yet |
| gettext | 0.24 | 1.0 | yes |
| harfbuzz | 14.5.0 | 15.2.0 | yes |
| icu | 78.3 | 79.1 | yes |
| pkgconf | 2.4.3 | 3.0.11 | yes |

- **icu 79.1**: its three patches still apply; the library sonames move to `.so.79` (msedit names them, so msedit r2).
- **harfbuzz 15.2.0**: no API or ABI break.
- **gettext 1.0**: mostly additions; the configure options the recipe uses are unchanged.
- **pkgconf 3.0.11**: the library's ABI broke, but nothing in the tree links it.
- **elogind 257.16**: 257 took over the musl fixes, so seven patches went (upstream now, or only for the tests);
  linger-path rebased, one include kept as a small patch. Tests are no longer compiled (`-Dtests=false`), release mode,
  SELinux and audit on.
- **ffmpeg 9.1** (the maintainer's decision, 2026-12-25; it had been held at 8.x since 2026-11-27): six of seven patches
  apply, the seventh is upstream. 9.1 compiles its Vulkan shaders with `glslc` at build time, so shaderc is a build tool
  now. CELT decoding is gone upstream. Not enabled: fdk-aac's xHE-AAC (non-free, cannot go into a GPL build) and ONNX
  Runtime (not in the tree). About 60 recipes build against ffmpeg, so the world is where any API breakage shows.

## The batch (commit `06cc65cb`)

The commit touches 80 recipes; these 77 changed version.

| Package | From | To | Built |
|---|---|---|---|
| ada | 3.2.9 | 4.1.1 | not yet |
| adguardhome | 0.107.80 | 1.0.3 | not yet |
| am | 10.7 | 11 | not yet |
| ansible | 14.6.0 | 15.1.0 | not yet |
| appmenu-gtk-module | 25.04 | 26.11.1 | not yet |
| bashrs | 7.4.3 | 8.0.0 | not yet |
| cmocka | 1.1.8 | 2.0.5 | yes |
| ddcutil | 2.2.1 | 3.0.2 | not yet |
| eigen | 3.4.0 | 5.0.1 | not yet |
| fast-float | 8.3.3 | 9.0.2 | not yet |
| fdk-aac | 2.0.3 | 3.0.0 | yes |
| frei0r | 2.3.3 | 3.9.2 | not yet |
| gdb | 17.2 | 18.1 | not yet |
| giflib | 5.2.2 | 6.1.3 | yes |
| glances | 4.5.9 | 5.0.1 | not yet |
| glaze | 7.2.0 | 9.1.0 | not yet |
| graphviz | 13.1.2 | 16.1.3 | not yet |
| libapparmor | 4.1.8 | 5.0.2 | not yet |
| libcap-ng | 0.9.6 | 1.0 | yes |
| libdvdnav | 6.1.1 | 7.0.0 | yes |
| libdvdread | 6.1.3 | 7.1.1 | yes |
| libetpan | 1.10.1 | 2.0.1 | not yet |
| libgit2 | 1.9.8 | 2.0.0 | not yet |
| libnfs | 5.0.3 | 8.1.0 | yes |
| libunibreak | 6.1 | 8.0.1 | yes |
| lmdb | 0.9.36 | 1.0.4 | yes |
| logisim-evolution | 4.0.0 | 5.1.0 | not yet |
| lxc | 6.0.4 | 7.0.0 | not yet |
| lxcfs | 6.0.6 | 7.0.0 | not yet |
| mastodon | 4.7.6 | 5.0.4 | not yet |
| matrix-seshat | 4.3.0 | 5.0.0 | not yet |
| mimalloc | 2.2.7 | 3.7.3 | not yet |
| mingw-w64-crt | 13.0.0 | 14.0.0 | not yet |
| mingw-w64-headers | 13.0.0 | 14.0.0 | not yet |
| mingw-w64-winpthreads | 13.0.0 | 14.0.0 | not yet |
| ms-gsl | 4.2.0 | 5.0.1 | yes |
| nettle | 3.10.2 | 4.0 | yes |
| nfs-utils | 2.8.2 | 3.2.1 | not yet |
| nng | 1.12.4 | 2.1.0 | not yet |
| nvme-cli | 2.16 | 3.3 | not yet |
| obs-studio | 32.0.2 | 33.0.3 | not yet |
| octoprint | 1.11.8 | 2.0.3 | not yet |
| opencascade | 7.9.3 | 8.0.2 | not yet |
| opencv | 4.13.0 | 5.1.0 | not yet |
| openttd | 15.3 | 16.0 | not yet |
| openvdb | 13.0.0 | 14.0.0 | not yet |
| par2cmdline | 1.4.0 | 2.1.0 | not yet |
| perl-net-ssleay | 1.94 | 2.00 | not yet |
| pgvector | 0.8.7 | 1.0.0 | not yet |
| pnpm | 11.25.0 | 12.31.0 | yes |
| ppsspp | 1.19.3 | 2.0.2 | not yet |
| prismlauncher | 11.1.1 | 12.0.0 | not yet |
| psi-plus | 1.6.143 | 2.1.16 | not yet |
| python-bitstring | 4.3.1 | 5.0.0 | not yet |
| python-cryptography | 50.0.2 | 51.0.1 | not yet |
| python-docling-core | 2.107.0 | 3.0.0 | not yet |
| python-libcap-ng | 0.9.6 | 1.0 | not yet |
| python-reedsolo | 1.7.0 | 2.0.13 | not yet |
| python-sentry-sdk | 2.74.0 | 3.1.0 | not yet |
| python-sphinxcontrib-jsmath | 1.0.1 | 2.0.0 | yes |
| python-tokenizers | 0.23.3 | 1.0.1 | not yet |
| python-uuid-utils | 0.19.0 | 1.3.0 | not yet |
| ripgrep | 15.2.0 | 16.0.0 | not yet |
| rustscan | 2.4.1 | 3.0.0 | not yet |
| shine | 3.1.1 | 4.0.1 | yes |
| stormcrawler | 3.7.0 | 4.0.0 | not yet |
| svt-av1 | 3.1.2 | 4.3.0 | yes |
| ttt | 1.11.0 | 2.0.0 | not yet |
| unicode-cldr-common | 47 | 49.1 | not yet |
| unicode-emoji | 17.0 | 18.0.0 | not yet |
| uriparser | 0.9.8 | 1.0.3 | not yet |
| utfcpp | 4.0.6 | 5.0.1 | yes |
| vikunja | 2.8.0 | 2.9.1 | not yet |
| waymore | 8.9 | 9.1 | not yet |
| wireshark | 4.7.4 | 5.0.1 | not yet |
| xapian-core | 1.4.29 | 2.2.1 | not yet |
| z3 | 4.15.1 | 5.5.0 | not yet |

- **Patches reworked** where the new source moved: cmocka (wordsize, into `cmocka_private.h`), xapian-core and
  obs-studio (regenerated), prismlauncher (Chimera's 12.0.0 version applies as it is).
- **Patches dropped** where upstream has the fix: giflib (two CVE fixes), libnfs, openvdb, nvme-cli, lmdb (its Makefile
  now versions the library and writes `lmdb.pc`; ours said 0.9.32).
- **nvme-cli 3** builds its own copy of libnvme as `libnvme3`, so it does not clash with the libnvme package, and declares
  its six optional libraries (json-c would otherwise have tried to download itself).
- Every patch applied and `dkbuild check` passed on all of them before the commit.

## Taken later

| Package | From | To | When |
|---|---|---|---|
| distrobox | 1.8.2.6 | 2.0.0 | 2026-12-28, the maintainer's decision: the Go rewrite. Not built yet; see its NOTES.md. |
| gnupg, libksba | 2.4.9, 1.9.2 | 2.5.25, 1.9.3 | 2026-12-28: GnuPG 2.4 reached its end of life on 2026-06-30, and 2.5 is upstream's stable series. libksba 1.9.3 is built. The recipe had downloaded freepg's patches but never applied them; whether to apply them is the maintainer's decision (its NOTES.md). |
| mgba | 0.10.5 | 0.11.0 | 2026-12-28: a real release (2026-12-24) that the upstream check had read as "2". The Qt 6 interface `mgba-qt` is built now, with SDL 3. |
| hledger | 1.52.4 | 2.0.3 | 2026-12-28: a new cabal freeze of our own for GHC 9.14.1 (Alpine has none for 2.0 yet), solved but not compiled; several of its dependencies move a major (brick, vty, network, tls, yesod-core). Alpine's persistent patch is no longer needed. |
| lame | 3.100 | 4.1 | 2026-12-28: real releases (3.101, 4.0, 4.1), from LAME's maintainer. The soname is unchanged. The decoder is off: libmpg123 would make a dependency cycle through libsndfile, and nothing that links libmp3lame uses the decoder. The first build found that musl's iconv refuses `//TRANSLIT`, so ID3 text was left out of tags; fixed in the recipe and enqueued. |

## Held back

| Package | Stays on | New major | Why |
|---|---|---|---|
| mbedtls | 3.6.8 | 4.3 | 3.6 is upstream's long-term-support branch until 2027. |
| protobuf, abseil-cpp | 35.1, 20260526.0 | 37.1, 20260817.0 | grpc, even its development branch, still pins protobuf 35.1 and abseil 20260526. |
| selinux-policy-targeted | 41.34 | 45.34 | Needs an enforcing boot test, and FenrirOS's own policy module checked against it. |
| systemd-boot | 256.11 | 263 | About 25 musl patches would need redoing: systemd took over musl support in 258. |
| ncdu | 1.22 | 2.9.2 | 2.x is a rewrite in Zig, and 2.9.2 builds with Zig 0.14 or 0.15; the tree has 0.17.1. 1.22 is the last of the C series. |
| libiio | 0.26 | 1.0.0 | GNU Radio 3.10's gr-iio is written against the 0.x API. |
| libimagequant | 2.18.0 | 4.4.1 | 4.x is Rust and ships no `Cargo.lock`, so it cannot build offline. |
| python-django | 5.2.19 | 6.1.4 | 5.2 is the long-term-support line. |
| elasticsearch, python-elasticsearch, python-elastic-transport | 8.19.25, 8.17.1 | 9.6 | The recipe's no-JDK patch needs rewriting for 9.x's Gradle build; the 8.x Python client refuses other servers. |
| libical | 3.0.20 | 4.0.9 | Evolution's data server 3.62 uses libical-glib's unstable API, and KCalendarCore 6.33 asks for libical 3.0. |
| dart-sass | 1.97.3 | 2.3.0 | 2.x, and the last 1.x release (1.109.0) too, needs Dart 3.13; the tree has 3.10.3. Sass 2 also removes the global colour functions (`transparentize`, `opacify`, `darken`) that adw-gtk3's stylesheets use about 50 times. Dart first, then adw-gtk3 upstream. |
| euro-office-core, euro-office-documentserver | 9.3.7.1 | 9.3.10 | There is no 10.x; 9.3.10 means re-deriving about a dozen pinned third-party commits: a job of its own. |
| python-pynfsclient | 0.1.5 snapshot | 1.0.6 | Nothing to take: the v1.0.6 tag (April) is three commits behind the recipe's snapshot of 2026-08-28, and NetExec 1.6.0 asks for the git head. |
| vikunja | 2.8.0 | (3) | There is no 3.x; it goes to 2.9.1 in the patch updates instead. |

## Not taken: not a new major of the same package

- **Recipes named after a series** (the new major would be a different package; if it is wanted, it gets its own
  recipe): botan2 (3), fuse2 (3), gcr3 (4), gtkmm3.0 (4), gtksourceview4 (5), libpeas (2), libxml++2 (5), llvm22 (23),
  ruby3.4 (4.1), sdl2-ttf (3).
- **The new "version" is not a real release**: john 3.1, timeshift 27, dia 2.0, ecl 26.5, yaru-icon-theme 29, the IBM
  Plex fonts.
- **Tags that are not releases**: code-oss 14, glslang 99, emscripten 64, jitsi-meet 99, intel-media-driver 600,
  libjpeg-turbo 10, metasploit 09, osslsigncode 64.2.16, ijs 10.0.0r, collabora-core 49.x, libva 3.12082008,
  libgweather 40.0, libmemcached-awesome 23, kismet 2200, xiphos 18, xapp 27, crystal 5, fish 11, fdpp 35, comcom64 3,
  cataclysm-dda 33. chromium 162.0.8222.0 is a development build, libreoffice 27.2.0.1 a release candidate.
- **Checked on 2026-12-28, not releases**: masscan 2 (a stray tag `v2`), rebar3 6, fail2ban 3, nutch 2.4 (2.x is an
  old branch). The other three of that list were real: lame 4.1 and mgba 0.11.0 are under "Taken later", dart-sass
  2.3.0 under "Held back".
- Handled elsewhere: ffmpeg-ladybird 9.1, qtmir 0.8.0, libchildenv 1.3.1.

## To watch during the world

- **qemu and libnfs 8**: libnfs changed its API in 6. gvfs and VLC handle the new one; qemu was not checked (its source
  had not downloaded).
- **xapian-core 2**: none of its users sets an upper version limit, but none says it supports 2 either.
- **ffmpeg 9.1**: about 60 recipes build against it.
- **libunibreak 8** (patch batch, soname 6 to 8): libass still needed libunibreak 6 on the test machine (dktest,
  2026-12-28); it rebuilds against 8 in the world.

To see what is still waiting, compare the "Built" columns above with `ls repo/x86_64`. `dkbuild upstream NAME` shows a
recipe's upstream releases again.
