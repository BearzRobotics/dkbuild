# Roadmap

Status as of 2026-11-25 (the section "Phase before the clean rebuild" is newer, 2026-12-05). "Built" means the repository holds an apk of the recipe's current version and release; it
does not mean the program was run or tested. Per-package requests are in `docs/requests.md`, current failures in
`docs/unbuildable.md`, the design in `SPEC.md`, the newest session state in `docs/handoff.md`.

Goal: a package set you define builds an image (ISO, disk image, rootfs). The
first target, rebuilding everything on the DKRescue boot disk
(`dkrescue.iso`, the stage 0 image) from recipes, is met; the tree now builds
much more than the disk ever had.

## Phase before the clean rebuild (2026-12-05)

The tree is merged (one tree, `/mnt/dkbuild`: repo of 5,202 apks, 3,215 recipes, the build root made from `images/container-build.toml` with the image tools in it,
`rootfs/image-tools` kept as the fallback for `dkbuild image`). `llvm` r12 (absolute paths in `libc++.modules.json`) and `base` r8 are committed and not
built: they start the wave. The two ISOs tagged 2026-12-05 (`iso-dkde-devel-20261204-2352`, `iso-dkde-devel-cli-20261204-2354`) passed the boot and install
tests (BIOS dklilo, UEFI GRUB with a Windows-like disk, UEFI systemd-boot). The world is stopped on purpose: what changes the toolchain, `base` or the build
roots goes in first, so that one wave covers it. Decided with the user 2026-12-05: everything below is in; dkde is the flagship desktop.

In this order:

1. **Queue into a running world** (`dkbuild enqueue NAME...` writes `work/queue/NAME`; the scheduler reads the directory when it picks the next package).
   First, because it makes the rest cheaper to test. See `docs/known-issues.md`.
2. **Roadmap and known-issues refresh**, `dkbuild check` on image files (bug), and the tree layout documented (one tree; `rootfs/image-tools`).
3. **A bug hunt on the code written since 2026-11-26**: image tool root, `discs`, `bootstrap`, `sandbox`, the merged cross-compile code (inactive), the
   installer tooling, the new tests. The first hunt (2026-11-25, 142 entries) is closed; see `docs/bugs/PROGRESS.md`.
4. **Stage 2** (B2): build roots filled from `repo/` with `apk add` and checked dependencies, and `tests/forgotten-dep.sh` switched on. Many recipes will
   fail until their dependencies are declared; this is why it comes before the wave.
5. **The `gcc` `provides`** for `so:libgccjit.so.0` (emacs and emacs-nox cannot be installed without it), and the reproducibility findings (firefox, emacs,
   Qt SBOM files), so they are done once.
6. **`fenriros.toml` becomes the dkde installed system** (the flagship; written 2026-12-05, not built: the build machine's extras are `images/buildpc.toml`): the dkde desktop on an installed disk, systemd-boot or GRUB or dklilo as chosen by
   the installer, no personal packages; the build machine's own extras (llama-cpp, ollama, Hyprland ...) move to a separate image.
7. **dksysconf** integrated as the optional add-on in dkde-devel and then in the flagship (it was agreed to come after stage 3).
8. **Docs** to the coverage of Chimera's handbook (`docs/os`, packaged as `fenriros-doc`), `tests/sync-os-docs.sh` keeps the package copy in step.
9. **Smaller items**: WASI libc, a vendored Hackage snapshot for pandoc, hledger and git-annex, the UEFI RTC interrupt and the dklilo countdown freeze,
   Secure Boot signing, `dkconsole` fix (its own project).
10. **The wave** (from `llvm` r12) and the clean rebuild from an empty repository; then the ISOs, tested and tagged as before.

### Repositories: channels and extra repos (decided 2026-12-05, after the clean rebuild)

Stable and unstable are two trees of the same recipes (unstable on a branch, newer versions); promotion is a maintainer decision, `contrib/repo-promote.sh`
(written). Extra repos (non-free ...) come from an optional recipe field `repo` (default main), each with its own directory, index and key, the public keys
in `fenriros-keys-<name>` packages (installing one is the opt-in; no key means main). Full design and build order: `docs/repositories.md`. The images' test
repository line is temporary: `tests/release-check.sh` fails before 1.0 while it exists.

## Where we are

- 3188 recipes in `packages/`: 2809 built, 5 built only at an older version or release, 374 with no main package
  (many never reached, or waiting for one that fails). `repo/x86_64` holds 6852 apk files. 50 more recipes wait in
  `wip/queue`.
- World runs repeat with `--keep-going` (`contrib/worldloop.sh`). Distinct failures: pass 4, 182; pass 6, 60
  (stopped by running out of memory); pass 7, 28 (stopped on request on 2026-11-25). Many fixes are not yet built.
- The work is on branch `new-build-machine`, on GitHub; the newest commits may be unpushed.
- Live ISOs: `images/dkde-devel.toml` was rebuilt on 2026-11-24 and tested in QEMU (BIOS, the disc's boot loader):
  the desktop, the login screen, an X11 sign-in and polkit worked. It was not tested on UEFI, VirtualBox or
  hardware. The other live images were last boot-tested around 2026-11-13 and not since the later package changes.
- Only x86_64 is built. `profiles/aarch64.toml` and `riscv64.toml` exist, nothing more.

## Done milestones

- **B0**: recipe reader, `check`, `graph`; the whole tree checks.
- **B1**: native builds in the unprivileged sandbox, signed apks, signed index,
  dependency scanning (`so:`/`cmd:`/`pc:`), world builds with `-P N`,
  `--keep-going`, a fast work cache (`DKBUILD_FAST_WORK`).
- **Stage 0 replaced**: LLVM, musl, zig, base, kernel, dklilo, dksh, dkde,
  rescue tools, installer and initramfs are all built from recipes.
- **ISO output**: `dkbuild image` makes tar, squashfs, directory and hybrid
  BIOS+UEFI ISO (dklilo). Live ISOs use `live-initramfs`.
- **Package and source discs**: `dkbuild discs` (see below).

## Open milestones

- **B2, stage 2: `--stage2` exists (2026-12-05)**, opt-in, `tests/forgotten-dep.sh` is on; still open: selfhost, the comparison, trying whole-tree builds. Original note: (roots filled from `repo/` only, a comparison with stage 1, and
  the forgotten-dependency test): not implemented. `tests/forgotten-dep.sh`
  exists but is skipped until stage 2. `base-devel` is built.
  Agreed 2026-11-26, to be started after the audit bug fixes and the next release, once the packages that cannot
  be installed are fixed. In two steps:
  1. **A base image made from `repo/`.** `images/container-build.toml` and `bootstrap-root <tar>` look like the
     two halves; neither has been tried for this. Make them work reliably (perhaps as one command), in a separate
     tree so the working DKRescue root is not replaced. This finds many undeclared dependencies, but not those
     that `base-devel` already includes.
  2. **Stage 2 itself:** each build installs its declared dependencies from `repo/` with `apk add` (checked
     dependencies, install scripts run) instead of unpacking files over the base image.
  Step 1 was tried on 2026-11-27: both commands work, and found gaps in `base-devel` and the toolchain packages,
  fixed in the recipes and to be tried again once they are rebuilt (docs/handoff.md).
  Expect many recipes to fail until their dependencies are declared. Keep DKRescue as the fallback and the first
  bootstrap. Decide whether the base image's version is recorded with each package (changing it rebuilds nothing
  today). Fits before the planned rebuild from an empty repository.
- **UEFI, to sort out after the world rebuild** (the user, 2026-11-27; the uncle uses BIOS). Seen in QEMU with OVMF
  on the ISOs made that day:
  1. **dklilo sometimes cannot read the ISO.** `/boot/initrd.img: IoError` or `/boot/vmlinuz: IoError`, or no login
     prompt in 120 s: with the desktop ISO, the first full boot failed, a retry booted, and of 8 repeats 4 booted, 2
     gave IoError and 2 timed out. The ISO's checksum and boot files were right. The CLI ISO booted in its one full
     run; it and the older ISOs were not repeated. The host was heavily loaded (load about 17), not ruled out. The
     loader on an ISO is the **DKRescue image's** dklilo (`dklilo mkiso-images` runs there), not the repository's.
     The error comes from the firmware's BlockIo read (`src/uefi/main.zig`).
  2. **No RTC interrupt** under UEFI on both QEMU machine types (`HPET_emulated: no`, none counted on IRQ 8). The
     `hwclock` service gets by with `--directisa`; the cause is open, and not only UEFI's: the uncle's BIOS machine
     times out the same way. q35 under SeaBIOS worked. A lead, not confirmed: on i440fx under SeaBIOS (kernel loaded
     by QEMU, `-kernel`) the clock worked with `rtc_cmos.use_acpi_alarm=0` and with `hpet=disable`, and timed out
     with `rtc_cmos.use_acpi_alarm=1`. No option was tried under UEFI. RTC wake alarms may be affected too (not
     tried).
- **B3, images**: partly done. The live ISOs boot; the installed-system image
  (`images/fenriros.toml`) still outputs only a tar, and the checks SPEC 13
  attributes to DKRescue's `CONSTRAINTS.md` cannot be run because that file is
  not in this repository (verified: absent).
- **B4 aarch64, B5 riscv64**: profiles only; no cross base set, repo, image or
  boot test. aarch64 is the next large item (zig cc aarch64 cross-builds work).
- **qemu-user and binfmt_misc** (SPEC 14 item 5): open. `qemu` (11.0.1-r2) is not
  built.

## Images and installation

| Item | Status |
|---|---|
| Live ISOs: base (CLI), rescue (DKRescue's successor, with rescue-tools and base-devel), dkde (desktop through greetd) | written; booted in QEMU on UEFI and BIOS around 2026-11-13, not retested since |
| dkde-devel live ISO (with Firefox, GRUB for BIOS, the installer) | 2026-11-24 build tested in QEMU, BIOS only |
| `dkinstaller` 0.0.6 on the live ISOs | built; installation not verified end to end |
| Installed system on UEFI: systemd-boot, ext4 root, no initramfs | documented in docs/install.md (manual) |
| Installed system on BIOS (dklilo or GRUB) | documented in docs/install.md; neither is verified on FenrirOS; grub 2.12-r6 has no recorded boot test |
| Other root file systems (btrfs, XFS) for installs | open: they are modules; design for an installed-system initramfs, and for building them in, is in docs/initramfs.md (not implemented) |
| Containers: `images/container.toml`, `container-build.toml` | written |
| Packages on the install and rescue ISOs (`iso_repo`) | open: no image sets it yet |
| Package ISOs and source ISOs | done, see "dkbuild features" |

### The beta ISO set (2026-12-16, the user)

Made when every package of the project is built and a first stable snapshot has been promoted (until then `/stable/` serves the same files as `/unstable/`, see docs/repositories.md).
The first beta uses the GNU userland. Names: `dkbuild image --tag TEXT` keeps each ISO as `out/archive/FenrirOS-vN-NAME-TEXT-YYYYMMDD-HHMM.iso` (with `.sha256` and the log); `--date` does the same without the tag.

| ISO (image file) | For | Public |
|---|---|---|
| `dkde` (`images/dkde.toml`) | the desktop, the main ISO of the beta | yes |
| `dkde-devel` (`images/dkde-devel.toml`) | the desktop with development tools and `dkreport` | yes |
| `rescue` (`images/rescue.toml`) | the rescue system: rescue-tools, base-devel, the static recovery tools | yes |
| `server` (`images/server.toml`) | a server without a desktop; services ship inert (AGENTS.md rule 7) | yes |
| `wsl` (`images/wsl.toml`) | Windows Subsystem for Linux, no graphical user land | yes |
| `wsl-devel` (`images/wsl-dkde-devel.toml`) | WSL with the dkde desktop and development tools (WSLg: retest with a fresh tarball) | yes |
| `uj` (`images/uj.toml`) | Uncle John's machine: far more than the others, the video drivers of his hardware | **private, never released** |

After the GNU beta, when the build server is running (docs/build-server.md): try the same set with util-core and util-unix as the default userland, `sh` of util-unix included. If it fails, the bug reports say where.

### Kernel and boot loader signing (added 2026-12-17, the user)

Why now: Easy Anti-Cheat Linux v2 (Fortnite's Linux beta, 2 December 2026) wants Secure Boot with a kernel and modules it can trust, and the server and rescue images are better for it too. Today
Secure Boot is off in every image, FenrirOS ships no signed loader, and kernel module signing and lockdown are off in `linux` (docs/os/boot-loader.md, docs/dklilo-secure-boot.md). `linux-gaming`
(written 2026-12-17, not built) has the kernel side of the anti-cheat list; it cannot start under Secure Boot until the steps below exist. In order:

0. **State, 2026-12-17 (from the dklilo session; docs/dklilo-secure-boot.md was written against 0.0.5 and is out of date):** the first stage below is **released in dklilo 0.0.6** (the package here is 0.0.7_rc6): `dklilo efi-loader --arch x64 OUT.efi`
   then `sbsign`; `dklilo install-uefi ESP --loader SIGNED.efi` refuses an unsigned loader over a signed one (exit 1, writes nothing, unless `--replace-signed`); `dklilo mkiso-images DIR --loader SIGNED.efi`; with
   Secure Boot on a `password` line is needed to edit or boot by hand. Gaps it reports itself: it reads `SecureBoot` but not `SetupMode`; `dklilo check` does not verify signatures or warn that a configuration has no
   password for Secure Boot; the 32-bit ARM loader cannot be signed by sbsigntool 0.9.4. Tests: its QEMU/OVMF scripts `l13-secureboot.sh` and `l13-secureboot-ca.sh`; **no real hardware yet**. The second stage (a signed settings
   image) is designed, not built (its SPEC 5.9 and `docs/decisions/verified-boot.md`). What is left for FenrirOS is steps 2 to 6 below, plus trying 0.0.6 on a real machine.
1. **The owner's own keys** (first stage of docs/dklilo-secure-boot.md; done in dklilo 0.0.6, see 0.): the signing tools packaged and tested (`sbsigntools`, `sbctl`, `efitools`; `sbctl` and `sbsigntools` have recipes), a dklilo release
   that signing tools accept and that reads the Secure Boot state and refuses clearly, `install-uefi` that never replaces a signed loader with an unsigned one, and the menu locked while Secure Boot is on.
   The tests in QEMU with `OVMF_CODE_4M.secboot.fd` and test keys (signed loader and kernel boot; unsigned or foreign-signed refused; no command-line editing).
2. **Signing on update** (`dk-secureboot` 0.1.0 written 2026-12-17: an apk trigger on `/boot` signs the kernels with the machine's own key, `SIGN=no` until enabled; tested with `tests/dk-secureboot.sh`, not built or tried on a
   machine; the loader is signed by hand for now, and `sbctl`, which makes the keys, is not built yet): after a kernel or loader package installs, sign it again (the key on the machine, never in an image or on the build
   server); `dkinstaller` gets the screen and the key enrollment; the ISO tests gain a Secure Boot boot. The private key of a machine stays on that machine.
3. **Our own keys on the project's kernels:** the build signs modules with a key made for the build and throws it away (general.config). A project key (kept offline, like the package signing key) is needed
   before `linux-gaming`'s forced module signatures can load anything built later (ZFS, out-of-tree drivers); decide where it lives and how a user's own modules get signed (MOK or a per-machine key).
4. **Lockdown and signed modules in the default `linux`:** a decision, not a task: `linux-gaming` has them, `linux` does not (they break hibernation, unsigned drivers and ZFS).
5. **Measured boot** (TPM 2.0 PCRs extended by the loader) and a **checked initramfs and configuration** (second stage of the dklilo document; a unified kernel image is the other way).
6. **Booting on any PC without enrolling keys** needs `shim` signed by Microsoft (review, SBAT data, the loader verifying the kernel through shim's protocol). Long term; make no choice that rules it out.

Open questions: which loader is the signed one (dklilo, systemd-boot, GRUB), what Epic's anti-cheat accepts as "a key it trusts" (read Epic's own requirements before promising anything), and whether a
distribution key is possible at all without shim.

Image keys: `packages`, `exclude`, `unwanted` (apk `!name`), `services`, `users`,
`issue`, `console` (agetty or dkconsole), `login` (console or greetd),
`autologin`, `session`, `output`, `iso_repo`.

## Toolchains

- Built: LLVM 23.1.5 (the system toolchain), llvm22 (22.1.8, which the Rust build uses), zig 0.17.1, rust 1.99.1
  from source (seed `rust-bootstrap`), go 1.27, nodejs 26, openjdk, musl 1.2.6, gcc 15.2.0, dart 3.10.3,
  emscripten 6.0.3.
- Not built at the current release: dotnet 10 (an older release is built), ghc 9.14.1 (see docs/unbuildable.md).
- **GCC 15 is opt-in**: `/usr/lib/gcc15`, versioned drivers, all languages that
  do not conflict with LLVM's; a recipe asks for it with `options = ["gcc"]` (GNU
  binutils and GCC instead of clang). Stage 0 of GCC itself is built on Alpine's
  GCC. GCC cross suites (arm-none-eabi, aarch64-none-elf, riscv64-unknown-elf,
  avr) are written. GRUB uses `options = ["gcc"]`. Nothing else builds with GCC
  unless it opts in; C++ from GCC keeps its own libstdc++ apart from libc++.
- **Faster GCC upgrades** (planned, 2026-11-27; not started). Every build of gcc starts from Alpine's GCC and does the
  three-stage bootstrap, even when the repository has our own gcc. That is a workaround of ours, not a GCC rule: with
  the previous package as the seed, an Ada tool built during the build did not start (`Error relocating ./xsnamest:
  interfaces__c___elabs: symbol not found`, 2026-11-16, the recipe's r4). Probably a libgnat that does not match the
  tool, **not diagnosed**. The automatic `-libs` splitting is not involved: it came later, and gcc has no `-libs`
  package (libgnat is in gcc-ada).
  - First: reproduce the failure and find which libgnat is loaded; fix it.
  - Normal rebuilds and minor updates: our previous gcc as the seed. For the same version try `--disable-bootstrap`,
    testing Ada both ways. This drops the stage 2/3 comparison, so test the built compiler by other means.
  - Major upgrades, and a rebuild from an empty repository (Alpine's seed again): keep the full bootstrap.
- **Missing: WASI.** No `wasi-libc` package, so Rust's WASI targets do not work and
  Firefox's RLBox libraries are not wasm-sandboxed.
- **Android NDK from source**: planned, not started in code. Survey and steps are
  in `wip/android-ndk/NOTES.md` (a dkbuild snapshot of AOSP pieces, a generator
  for the stubs, then `android-ndk-sysroot`, `-runtimes`, `android-ndk`).
- **Rust in the kernel**: ready, off. The tree has `rust`, `rust-src` and
  `bindgen`; turning it on needs `hostdeps`, `CONFIG_RUST=y` and a release bump.

## Desktops

- **dkde** (default): dkde 0.3.5, dkconsole 0.2.0, dkman 0.6.0 (as `man`), greetd, NetworkManager, gvfs,
  firewalld, PAM and elogind; `desktop-dkde` pulls in the optional dependencies, `desktop-dkde-core` is the rescue
  set. Built; the live ISO reaches the desktop in QEMU. The login screen preselects the X11 session (dkde-wm).
- **Hyprland** 0.57 (`desktop-hyprland`), **labwc**, wayland, mesa, Xorg (`xserver-xorg` 21.1.24), Qt 6, GTK 3/4:
  built.
- **LXQt** (lxqt-panel 2.4.1) and **SDDM**: built. **Plasma 6.8**: written, plasma-workspace and plasma-desktop not
  built. **Xfce**: removed on 2026-11-16.
- **Lomiri**: recipes in `packages/` (moved from the queue); lomiri, mir and qtmir not built.
- XLibre 25.2.4 (`xlibre-xserver`, with its libinput, nouveau and intel drivers) replaces Xorg in the desktops and the images (2026-12-12): written, not built. Phoenix is not packaged.

## Applications

Status words: built, written (not built), failing (last world run), blocked.
Details and per-package notes: `docs/requests.md` and `wip/`.

| Group | Built | Not built (recipe present unless said) |
|---|---|---|
| Shells, CLI, editors | zsh, fish, nushell, vim, gh, msedit, Kate, Zed, Helix, Micro, ttt | emacs, KDevelop, Zig IDE |
| AI | llama-cpp, ollama, whisper.cpp, claude-code, python-docling | llama-index; PyTorch recipe present, state not checked here |
| Web servers and PHP | nginx, caddy, PHP 8.4, Nextcloud, Forgejo, Gitea | |
| Virtualization and containers | ZFS (prebuilt per kernel), Incus, libvirt, moby (Docker), Proxmox VE (`proxmox-ve`, `pve-manager`) | qemu, podman |
| Browsers and mail | Firefox | Thunderbird, Betterbird, Brave; plain Chromium moved to `wip/queue` |
| Electron | | electron, Code - OSS |
| Office and OCR | Euro-Office core, Libera Suite, tesseract, ocrmypdf | LibreOffice, Euro-Office document server, Collabora core |
| Media and graphics | ffmpeg, mpv, OBS, GIMP, Inkscape, Krita | Kdenlive, Blender, Audacity |
| Games and emulators | Wine, dolphin-emu, fdpp | MAME, ScummVM, RetroArch, 0 A.D., dosemu2 (waits for dj64dev) |
| Electronics and CAD | avr-gcc, OpenOCD, ImHex | KiCad, FreeCAD |
| Security | metasploit, SELinux userspace and Red Hat's targeted policy (not tested on a running system) | ufw and SearXNG are only in `wip/queue` |
| Flatpak | flatpak | flatpak-builder |
| snapd | dropped: needs systemd (docs/decisions/0003-no-snapd.md) | |

## dkbuild features

- Dependency stores so that builds stay offline: Go, Rust (`cargodeps`), Zig, npm
  (`npmdeps`, yarn 2+ through `yarn-lock` with the `yarnberry` option, pnpm), Python (`pydeps`, `python-lock`),
  Gradle, NuGet, gems, Dart pub, Haskell (`hackagedeps`, `hackage-lock`).
- Snapshots (`src/scripts/snapshot-*.sh`) for projects whose checkout downloads as it
  builds: electron, brave, dart, dotnet, euro-office and others. `snapshot-android-ndk` is
  planned.
- `selfhost` and `stage0deps` (a toolchain built with a seed, then with itself);
  `noscan`, `!repo-iso`, `@built` subpackage dependencies, `options = ["gcc"]`.
- `dkbuild upstream` (newer upstream releases; `upstream.toml` overrides; units in
  `contrib/systemd/` that the user enables), `outdated [--bump]`, `prune`.
- `dkbuild discs`: repository and source ISOs (`images/repo.toml`,
  `images/source.toml`), one image (`--media usb`) or sets for cd to bd100, each
  disc with a signed MANIFEST and `import.sh`. Tested on a 4-CD set.
  `!repo-iso` keeps a package off the repository disc.
- `import-cbuild` converts Chimera templates. A Solus `package.yml` importer was
  dropped: recipes come from Chimera's templates and Alpine's packaging.
- `image --verbose`, `world --keep-going`, `--tree DIR`.
- Tests: `tests/run-all.sh`, `tests/qemu-iso.sh`.
- The build tree and repository can live on another disk through links (the build machine uses `/mnt/dkbuild`);
  `contrib/worldloop.sh` runs world passes as a systemd user unit.
- Open: dkbuild takes no lock on the repository, so two builds at once can damage its index.

## Blocked and unwritten

- Blocked or not written: Netdata, Cockpit (needs systemd). Paperless-ngx, Mayan EDMS, Taiga, ERPNext, Twenty and
  Joplin are unblocked by `pydeps` and `yarn-lock` but not yet written.
- Unwritten special cases (reasons in `wip/README.md`; PDFium now has a recipe that packages a prebuilt library): Frida, Anki,
  OpenKiosk, Bitwarden desktop, Issie, RustDesk client (Flutter is glibc-only),
  KeePass 2 and gbrainy (Mono), epson escpr2 (source RPM), MatterControl.
- Not planned: Frappe Books and Maybe Finance (archived).
- Not packaged: qt5ct (Qt 5 itself is in the tree now), hfsprogs, waylock, gtklock.
- Unfinished helper work is in `git stash list` ("unfinished agent work
  2026-11-13"): Brave keys and Leo licence, Euro-Office unbundling, legacy OVMF,
  ifupdown2/FRR, PBS client, Erlang/Elixir/RabbitMQ, grpc and Zabbix APM.

## Policies and decisions

- **Inert server packages**: no enabled service, no default credentials, no active
  web site, port or cron job; configuration ships as samples
  (`docs/requests.md`). App-created default logins are acceptable; commercial
  add-ons are included unless the licence forbids redistribution.
- **Static libraries**: every library also ships a `-static` package; never
  `--disable-static` without a stated reason.
- **Build libraries, not disables**: package an optional library instead of
  configuring the feature off, unless there is a reason.
- **Optional dependencies are runtime dependencies on the desktop**
  (`desktop-dkde`).
- **Offline builds**: network only at fetch time; vendor or pin anything a build
  would download.
- **Documented source edits**: `sed` or a `.patch`, but every change is explained
  in the recipe. Editing a built recipe, even a comment, marks it as changed (`dkbuild outdated`).
- **Builds**: Claude runs world and repairs failures when the user asks for that (standing orders in
  docs/handoff.md); since the evening of 2026-11-25 building is stopped until the user asks.
- **GCC exception**: LLVM is the toolchain; GCC only where a recipe opts in.
- **Rust**: a seed compiler is enough (the mrustc chain is out of scope); the
  system `rust` and `zig` are for building packages, users get rustup.
- **Boot**: dklilo for live ISOs, systemd-boot for installed UEFI systems.
- Work order of 2026-11-11: virtualization, then low-level optional features, then
  the Electron family, then Brave and Euro-Office.

## Long term

- **aarch64 and riscv64**: cross base set, repos, images, boot tests; then
  ppc64le, loongarch64, armv7, i686, s390x as LLVM builds them. A bootloader for
  them is open (dklilo covers x86_64 live media only).
- **Clean-rebuild test**: when all packages build, back up `repo/` and rebuild
  everything from an empty repo (stage 0 seeds allowed), then compare.
- **Source-ISO rebuild test**: rebuild from `images/source.toml`'s discs with no
  network.
- **Packages on the install and rescue ISOs** (`iso_repo`), BIOS installs, and
  stage 2 as above.
- Optional per-target GCC cross suites and every LLVM backend stay as they are:
  AVR code is built without LTO.
- **A system-setup tool of our own: `dksysconf`** (started 2026-12-02, the user: "if it's a real use case, let's do it"; repository /stuff/git/dksysconf with the specification, the requirements and the task survey; no program yet). Was: idea, 2026-11-27.
  Modeled on the ideas of Solus's usysconf (the Go version, github.com/getsolus/usysconf, keeps its rules in TOML;
  only its READMEs, some folder listings and recent history were read), written for apk rather than ported.
  - apk keeps deciding when to run it, through its triggers; the tool does the setup and can rerun it to repair a
    system. It tracks no packages.
  - Rules: small TOML files, which packages ship: the program to run, when it is needed, what must run first.
  - Commands: `list`, `run <name>`, `run --all`, and a preview of what would run.
  - Every task safe to run again. Failures logged by name, with a failing exit status and an easy retry.
  - Works on another root (image builds), skipping what needs a running system, such as restarting a service.
  - It may run as root: rules only from protected system folders; commands run without building shell strings.
  - Zig, like the other tools.
  - **First:** wait for a real need (setup scripts repeating the same work, or users needing an easy repair). List
    what today's triggers and install scripts do (some work belongs only to install or removal and must not be
    rerun as repair), test what apk can already rerun, and try a few existing triggers to see whether a separate
    tool makes things simpler. After the uncle's boot problems and the world rebuild.
- **x86-64-v3 copies of hot shared libraries** (added 2026-12-29, the user: "a future roadmap for a better build
  server"; not decided in detail). The glibc-hwcaps idea that Solus, Clear Linux and openSUSE use: a library is
  built a second time with `-march=x86-64-v3` (AVX2, BMI2, FMA, MOVBE) and the loader picks that copy on CPUs that
  have them; programs stay one binary, older CPUs never see the copy. Static programs are out of scope (they only
  gain through libraries that pick their code at run time themselves).
  - **Waits for a build server with AVX2.** The i7-920 can compile v3 code but cannot run it, so the copies'
    test suites could not run there.
  - **Loader:** musl has no hwcaps; it searches `/etc/ld-musl-x86_64.path` or `/lib:/usr/local/lib:/usr/lib`. Plan:
    a small patch to `ldso/dynlink.c` that puts `/usr/lib/x86-64-v3` first when CPUID (and XGETBV, for the AVX
    state) shows the v3 set, decided at each program start, with a test. Not a path file written at boot: a disk
    or image moved to an older CPU would then crash every dynamic program, init included, with SIGILL.
  - **dkbuild:** a recipe option such as `hwcaps = ["x86-64-v3"]` builds the recipe twice and puts only the shared
    libraries (same names and sonames) in a `NAME-x86-64-v3` subpackage under `/usr/lib/x86-64-v3/`, which an
    installer step or meta-package adds only on CPUs that have the set.
  - **Which libraries:** by benchmark, not across the board; the usual gain is 0 to 10 %. Many hot libraries
    already choose their code at run time (ffmpeg, x264, dav1d, OpenSSL, zlib-ng, libjpeg-turbo, pixman, OpenBLAS),
    and work on musl and in static programs. Compilers' `target_clones` uses IFUNC, which musl lacks, so code that
    relies on it stays at the baseline. Candidates: libvips, libpython, SQLite, the GLib/Pango/Cairo stack, image
    libraries without their own dispatch, numerical libraries built without it.
  - First: the loader patch and two or three libraries, measured, before more.
- **Package deltas** (for discussion, not decided): a patch from the previous
  release of a package to the new one, to cut update downloads. The user knows
  it from the Solus project. Producing them is the easy half (a binary diff of
  the unpacked payloads written at publish time, next to the new `.apk`, with a
  rule for how long old packages are kept); applying them is the hard half
  (apk-tools has no delta support, so it needs a patch or a wrapper; the client
  needs the exact old package or a file-level delta against the installed
  files; the result must verify against the signed package). Reproducible
  builds and early cutoff (SPEC 7) already keep unchanged packages from being
  republished, and make deltas small. Discuss before any work.
