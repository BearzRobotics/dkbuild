# Handoff (2026-12-12): dkde-devel ISO run, then daily drivers (brave first), then a monitored world run

## 2027-01-01 17:45: shut down for hardware work; how to resume (read this first)

The build server was shut down on purpose (shelves in the closet). Nothing is broken; a world pass was running.

**Before power-off.** `sudo dinitctl stop dkbuild-world` (stops the loop and the build in progress: bun 1.5.0, started
16:17). Then power off.

**After boot.**
1. `mountpoint /mnt/dkbuild && ls repo/x86_64/ | head -1`: the build drive is `nofail` in fstab, so a missing drive does
   not stop the boot; worldloop.dksh refuses to start without `repo/x86_64/` (`work/worldloop.err`).
2. Caddy (the repo on `:8080`) is enabled and comes back by itself. `dkbuild-world` is not enabled:
   `sudo dinitctl start dkbuild-world`. It prunes, then runs a new pass (`work/world21.log`).
3. `./zig-out/bin/dkbuild enqueue bun blender base-files live-initramfs fenriros-doc dkinstaller` (enqueue needs a
   running world; the queue makes them next). The last four carry the fstab order fix (`/dev` before `/dev/pts`,
   `140344bb`, `ba987ace`; dkinstaller 0.0.9-rc.25 is released); this machine's `/etc/fstab` was fixed by hand
   (the old one is `/etc/fstab.bak-20270101`).
4. Watch for failures: `contrib/build-server/watch-failures.sh` (new, committed) waits for a failure line not reported
   before, prints it and exits; run it again after each fix. Its state is `~/.local/state/dkbuild/watch-seen.txt`
   (world20's failures are in it; world21's are all new). Start it once `work/world21.log` exists.

**What was in flight** (all committed and pushed; none built yet):
- **bun 1.5.0 r1** (never built). Each run got further: npm offline cache for three lockfiles, libgcc_s -> libunwind for
  the Rust proc macros, `TAR_OPTIONS=--no-same-owner`, musl host detection (`detectLinuxAbi` looked only for
  /etc/alpine-release), the Rust runtime's V8 symbol names for libc++ (`b37399cd`). The 14:21 run **compiled and
  linked** bun; only the recipe's path was wrong (`build/release`, not `build/release-local`; `cb8d1607`). Bun's own
  binary checks warn (libc++/libunwind shared, one static initializer) but do not fail a local build. See
  `packages/b/bun/NOTES.md`.
- **blender 5.3.1 r1** (never built). Fixed so far: `<charconv>`, OpenVDB 14's `io::File::open()` without `delay_load`
  (`8fa17f2e`), fmt 12 (`fmt/core.h` -> `fmt/format.h` in every file that includes it; `a2d7ba5c`). The last run got
  to the geometry nodes, well past configure. New deps built today: meshoptimizer 1.3 r2, ktx-software 4.4.2 r2, draco r2.
- Built today: dbus-cpp r5 / process-cpp r3 / biometryd (mold 3.1.0 in the build root), opencv 5.1.0,
  openshadinglanguage 1.16.2, chibi-scheme, chicken, chisel, chez-scheme.

**Still open** (older): openssl's `c_rehash` needs perl; the glib <-> glib-libs cycle; ~109 rebuilds that
`dkbuild check --repo` suggests; binaryen 129 vs Emscripten's 134; a `dkbuild doctor` check that the build root's mold
matches repo/'s (see the note on toolchain drift: builds use `rootfs/dkrescue`'s tools, which repo/ never upgrades).

**To resume with Claude:** open Claude Code in `/home/build/dkbuild` and say: "Read the 2027-01-01 entry of
docs/handoff.md, restart the world as it says, and keep monitoring the world and fix issues as they come up."
Passwords are not written here or anywhere else; give them again if Claude needs sudo or the test machine.

## 2026-12-25 20:00: the dedicated build server; world running under dinit

**The machine.** Builds moved to a dedicated FenrirOS build server (8 cores, 30 GB RAM, `192.168.1.173`, address from DHCP: reserve it in the router). The tree is a
checkout at `/home/build/dkbuild` on `master` (the `new-build-machine` branch of the entries below is merged); the old `/mnt/dkbuild` was rsynced to a 3.6 TB drive mounted at
`/mnt/dkbuild` again (fstab by UUID, `nofail`). The tree's links were made again: `repo/x86_64`, `logs/x86_64`, `cache`, `work`, `rootfs`, `out` -> `/mnt/dkbuild/...`.
- Not on the drive: `logs/` (an empty `/mnt/dkbuild/logs/x86_64` was made; old build logs are on the old machine, if anywhere) and the contents of `work/` (kept build roots such
  as brave's `--reuse-root` tree are gone).
- The signing key is in `~/.config/dkbuild/signing.rsa` (from `/mnt/dkbuild/dkbuild-key-backup/`; checked against `keys/dkbuild-signing.rsa.pub`).
- **Build dkbuild with `zig build --release=safe`.** A plain `zig build` is Debug, and its scheduler spent over six minutes before the first build of a world run (found from the
  stack: `sched.waitLists` -> `Tree.provider`). `5d040b8d` gives the tree a name index (planning 4.0 s -> 1.7 s, same plan); installed in `zig-out` at 19:56.
- git: identity `BearzRobotics <HolyFenrir@protonmail.com>` as in the history (global config); `origin` is `https://github.com/...` (not `www.`), so `gh`'s credential helper is used.
  The day's commits are **pushed** (through `5d040b8d`); this handoff entry is committed, not pushed.

**Services (dinit, not systemd).** `contrib/build-server/install-dinit.sh` (new) installs `dkbuild-cgroup` and `dkbuild-world` from `contrib/build-server/dinit.d/` for the tree it
is in; `build-server-setup.dksh` still does the `/srv/dkbuild` layout with the same templates (now with `@TREE@`, `@HOME@`, `@PARALLEL@`). Installed here as
`install-dinit.sh --parallel 3 --repo-port 8080 --proxy 192.168.1.0/24 --enable --apply`.
- `dkbuild-world` runs `contrib/worldloop.dksh` as `build` in the cgroup `/dkbuild` (26G). **Started by hand, not enabled**: after a reboot `sudo dinitctl start dkbuild-world`.
  Stop: `sudo dinitctl stop dkbuild-world`. Logs: `work/world<n>.log`, `work/worldloop.log`, `/var/log/dkbuild-world.log`.
- It goes through `/etc/dinit.d/dkbuild-world.sh` (labelled `initrc_exec_t`): SELinux denies `init_t` running a file from a home folder.
- `DKBUILD_PARALLEL` (in `/etc/dkbuild/env`, now 3) is the loop's `world -P`; recipes with `jobs:N` still run alone. **dinit reads the env file when it loads the service**: after a
  change, `dinitctl stop dkbuild-world; dinitctl reload dkbuild-world` before starting (the script prints this now; the first restart ran `-P 1` because of it).

**The repository on the LAN.** Caddy here serves the repository only, plain HTTP on port 8080 (`contrib/build-server/Caddyfile.backend.in` -> `/etc/caddy/Caddyfile`), enabled at
boot; firewalld lets `192.168.1.0/24` reach 8080. `/stable/`, `/unstable/` and `/x86_64/` all serve `repo/` (stable is unstable for now, the user's decision; the blog post covers it).
A machine at home uses `http://192.168.1.173:8080/stable/x86_64/Packages.adb` (or `/unstable/`) in `/etc/apk/repositories`; the packages are signed, so HTTP is fine.
The mail/web server's Caddy (not set up yet) will hold the names and certificates and `reverse_proxy` `repo.fenriros.dev` to `192.168.1.173:8080`.
- SELinux: the moved drive was all `unlabeled_t` (Caddy got 403). The repository's label (`httpd_sys_content_t`) comes from the CIL module `dkbuild_repo`
  (`/etc/dkbuild/dkbuild_repo.cil`, `semodule`); new packages are written inside `repo/x86_64` and inherit it. The rest of the drive is still `unlabeled_t`.
- **Open:** `semanage` crashes (`No module named 'audit'`): `packages/a/audit` is built `--with-python3=no`, and `seobject.py` needs those bindings. Building them is the fix
  (`build-server-setup.dksh` still calls `semanage`). **Open:** the caddy package's dinit service sets no `HOME`, so Caddy logs errors about `/root/.config` (harmless here; `packages/c/caddy/files/caddy`).

**World.** Pass 4 (`work/world4.log`, started 19:38 with `-P 3`): 536 to build plus the recipes whose build scripts changed with the mold macros (`604f199f`); identical
results are kept. At 20:00, llvm 23.1.5 r13 was building alone; no failures, no OOM kills. dksh 0.16.0-alpha.9 (`7637108e`) is enqueued. Passes 1-3 built nothing
(the stops and restarts above).

**dksh 0.16.0-alpha.9** (pre-release, opted in): every `.dksh` in the tree passes `dksh -n` with alpha.8 and alpha.9 (`docs/screenshots/oops.dksh` fails on purpose), and none compares
error text. Its tarball lacks `zig-pkg/`: filed as BearzRobotics/dksh#1 (the user asked); `zigdeps` fetches the dependencies meanwhile.

**The mail and web server.** `images/mailserver.toml` (private; `images/server.toml` plus mox, prosody, caddy, zine, git, moby and docker; repository lines to `192.168.1.173:8080`;
nothing of that enabled). **Do not build it until the world run is done** (the user). It gets the static address `192.168.1.167` at install. The installer's manual network setup did not
work when the user tried it; the user fixes dkinstaller on the laptop/desktop. Still open from 12-19: the mini PC's NVMe did not show up with the server ISO.

**Not written:** the `docs/build-server.md` section on this layout (the user stopped that edit); that page still describes only `/srv/dkbuild`.

## 2026-12-19 23:45: server ISO made; Fable tested; John's ISO not ready

Committed on `new-build-machine`, nothing pushed (about 160 commits ahead). `dkworld` is running pass 49 (`work/world49.log`), compiling brave; queued packages wait for it.
Linger was turned on for the build user (`loginctl enable-linger`), so that `dkworld` and `dkbuild-caddy` (fenriros.dev and repo.fenriros.dev) survive a logout; undo: `loginctl disable-linger`.

**Service files moved (2026-12-20, not built, not committed):** all packages now install their dinit services in `/usr/lib/dinit.d` (160 recipes, `dinit-services` r27, `dkconsole` with `-Ddinit-dir=lib/dinit.d`); only `boot` (with `boot.d`) and `keymap` stay in `/etc/dinit.d`. `image.zig` copies `tty1` and `greetd` to `/etc/dinit.d` before editing them, and its `boot.d` links are absolute. SELinux: `fenriros.fc` labels `/usr/lib/dinit.d` (selinux-policy-targeted r13). **Still to do in dkinstaller** (its own repo, not edited): `plan.zig` `selinux_service` and the `ln -sf ../selinux` step (1370, 1405) and the `filesystems` log sed (982-983) look in `/etc/dinit.d` and now silently skip; `probe.zig:1485` looks for `text-boot` there; docs/ISO-REQUIREMENTS.md lines 120 and 138. Unknown until a boot test: whether dinit follows the old dangling `../NAME` links in `boot.d` (dinit-services' upgrade script rewrites the ones it can).

**Failing:** return-to-albion, blender, cef, chromium, directx-shader-compiler, openpgl (the last two not looked at this pass).
- return-to-albion r8 is in `repo/` but **broken** (no .NET files in the launcher; Godot exits 0 when the C# publish fails). r9 is queued: it fails and prints the MSBuild log. The same export works on the test PC, outside the sandbox.
- blender r9, chromium r5, cef r6: fixes committed, no clean retry yet.

**Fable II** (`fable-2-recomp` r8): built from the user's disc on the test PC (with the r8 change by hand), reaches the title screen; the launcher opens. Gameplay, controller and sound untested.
Upstream write-ups with patches, **not posted** (the user files them): `docs/upstream/`. Albion's only after it builds and runs.

**John's ISO** (`images/uj.toml`, now on the stable channel of repo.fenriros.dev): not ready. `bup` in the index still needs Python 3.14, and 20 of its packages have newer recipes unbuilt (grub 2.14, firefox, thunderbird ...).
Then: `dkbuild image images/uj.toml`, boot tests including the BIOS install with dklilo (`tests/iso-install.py`); a fresh install with dkinstaller, his files backed up first.

**Server (mini PC, mail/XMPP):** good ISO `out/archive/FenrirOS-v0-server-20261219-0409.iso`. Its NVMe drive did not show up: waiting for the user's `lsblk -o NAME,SIZE,MODEL,TRAN`, `nvme list`, `dmesg | grep -iE 'nvme|vmd'`.
After installing: `apk upgrade` (logrotate r2), then mox r2.

**Test PC** (<test PC address>, may break): upgraded to the current repo, `heimdal` swapped for `krb5` in world (old list `/root/world.before`); Claude's key `~/.ssh/claude_testpc` works for root and test; the extracted game is in test's `~/.local/share/fable-2-recomp` (8 GB; 7 GB free).
Installs from before the MIT Kerberos switch with `heimdal` in `/etc/apk/world` cannot install anything that needs krb5 (dotnet): `sed -i 's/^heimdal$/krb5/' /etc/apk/world && apk upgrade`.

**Also built:** dkde 0.3.9_rc20, dksh 0.16.0_alpha5, freetype r2 (brotli). ISO tests have profiles and dksh ports (`tests/`).

## 2026-12-15 (evening): the day's changes; the site goes live

Everything below is committed locally on `new-build-machine`, nothing pushed, and unbuilt unless it says so. `dkworld` is on pass 19 (chromium building when this was written); queued after it: dksh 0.16.0_alpha1 (pre-release on purpose), abiword r8, cockpit r3, biometryd r5, cef r4, dj64dev r3, vaultwarden, rbw, wsl-setup r2, base r12, dkalternatives r2, dkreport, arpack-ng r2 (enqueue arpack-ng and blender r5 if they are not).
- **Repository channels** (`docs/repositories.md`, `docs/os/updating.md`): unstable is `repo/` (`https://repo.fenriros.dev/unstable/x86_64/`; the old `/x86_64/` is unstable too), stable is a dated snapshot made by `contrib/promote-stable.dksh` (none made yet: promote one before building ISOs, they list stable). DNS for repo/www/fenriros.dev points at this PC on the home network.
- **New packages** from the video lists (OpenToonz and the rest already existed; maxima, wxmaxima, octave, hugin, meshlab, natron, gnuradio, qgis and their libraries are new), remote desktop (wayvnc, neatvnc, xrdp, xorgxrdp, x11vnc, remmina r2; all inert), Signal Desktop and the native clients gurk, flare, signal-cli.
- **WSL** (`docs/os/wsl2.md`): the FenrirOS WSL distros failed with `E_UNEXPECTED` because WSL read FenrirOS's fstab; `wsl-setup` r2 sets `[automount] mountFsTab=false` (tested on a real Windows 11 PC; the PC's two distros were fixed by hand). The WSL images now carry the repository lines; `wsl.toml` is the default, the dkde WSL image is optional. dkde-session does not start on WSLg (the compositor gets no `wl_compositor`); the old tarball was used, retest with a fresh one.
- **base r12** depends on dksysconf. **dkalternatives r2**: help says changes need root and stops early; bare command opens the menus. **dkreport 0.1.0** (`docs/diagnostic-report.md`, `docs/os/reporting.md`): in the dkde-devel ISO and its WSL image; tested on Ubuntu only.
- **Servers**: `contrib/vaultwarden-setup.dksh` + `docs/vaultwarden.md` (the vault goes on the test machine once it is reinstalled; router name vault.fenriros.dev to be set to <test PC address> then).
- **Community and AI**: root `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, issue template, README; the shared `ai/AGENTS.md` (canonical v2026-12-15) is in 22 repos; diverged copies not touched: dkconsole, dksearch, util-terminal, aimgr.
- **Website** (`/stuff/git/fenriros-web`): software, contribute and about pages, mobile menu, `tools/publish.dksh`. Published with `tools/publish.dksh --docs` to `public/` (served by Caddy on this PC) on 2026-12-15 evening; not pushed to GitHub. Screenshot shot list: `docs/screenshots/README.md`.
- **Failures this pass**: abiword, cockpit, cef, biometryd, dj64dev, arpack-ng (fixed or given diagnostics), chromium running. Skipped dependents: euro-office-desktopeditors, dosemu2, comcom64, kmymoney, octave, blender (blender r5 drops the nonexistent python-numpy-devel).
- **To do**: first stable snapshot; new ISOs and a fresh WSL tarball (then retest WSLg); rebuild `zig-out/bin/dkbuild` when the world run stops; put the test machine on a new ISO; vault; screenshots; the shared AGENTS merge for the four diverged repos.

## 2026-12-14 (early morning): internet going away for a while; how to pick up

The user said the internet will drop for a bit. Builds are offline, so `dkworld` keeps running; only `dkbuild fetch` and cross-session messages that need a download wait.

**State:** `dkworld` (user unit) builds the world; check `systemctl --user is-active dkworld`, `tail work/world17.log`, `work/worldloop.log`. Logs: `less -R +G work/world17.log`.
**Changes since the 23:30 entry (committed locally, not pushed):**
- dksh 0.15.0 r1 (replaces the 0.14.0 r3 recipe; modules and drop-ins come with the install) and util-core 0.6.3: built and in `repo/x86_64`. dkman 0.7.5 and util-terminal rc7 stay pinned to util-core 0.6.2.
- selinux-policy-targeted r12: `role unconfined_r types gnome_atspi_t;` (the session's org.a11y.Bus could not start; found by the dkde session on the laptop). Queued, unbuilt, untested.
- The three world failures fixed and queued (r2 each): embree (`<type_traits>` include by sed in setup; mitcad and mitcad-cycles were skipped because of it), apache-tika (zip path `/build/sources/...`), browsh (`cd /build/browsh-$version`: `$srcdir` is `/build` there; if it fails again, the log's working folder is the lead).
- Images: public ISOs dkde, dkde-devel (new, slim, with qemu), base, rescue; `uj` is private for John; every ISO carries ZFS; Intel and Nouveau drivers in the desktop images. ISOs not built yet.
- dksh 0.16.0-alpha.1 (branch hardening-0.16) has profile.d built in; not released. When 0.16.0 is a release: package it and drop our `profile.dksh`.

**Standing orders:** enqueue any release from the user's projects (`dkbuild enqueue NAME`) after the recipe edit, `dkbuild fetch` and a commit; do not push or post; fix failed recipes in batches; do not edit `contrib/worldloop.sh` while `dkworld` runs; never `git checkout` files in the user's uncommitted set (zfs r5 bump etc.).
**To do after the world run:** the ISOs, kdenlive and other daily drivers, live tests on the test machine (dkalternatives, FreeCAD after openblas r2, dkconsole rc8, dksh 0.15.0, consolefont), dksysconf rc.8 (the user pushes the tag), the stale zfs header comment.

## 2026-12-13 23:30: world run started; the day's changes; OS docs audited

**Running:** user unit `dkworld` (contrib/worldloop.sh: prune, then `world --keep-going --color=always`, repeated until a clean pass; MemoryMax=26G, OOMPolicy=continue, ManagedOOMPreference=omit). Logs `work/world17.log`, `work/prune17.log`, one line per pass in `work/worldloop.log`. Plan was 1303 to build, 2197 up to date. chromium and euro-office were fetched first. Stop: `systemctl --user stop dkworld`. electron/code-oss/kdenlive come back as world builds (their old trees were deleted; brave 1.99.57 r3 is in repo/). The `dkheavy` unit was stopped by me, `dkafter` installed the new dkbuild binary (with `--help`) and cleaned the old kept trees.

**Committed since the last entry (all local, nothing pushed), none built yet; the world run builds them:**
- linux-headers 7.3.8 and bash r8 (the hold was reverted, `6a22821a`).
- dkalternatives 0.2.0 (dksh tool, POSIX shims, trigger), go r2 (`gc` provider), gcc-links (plain gcc names and a `gccgo` provider for go), openblas r2 (DYNAMIC_ARCH: FreeCAD died with SIGILL on the Intel N95 test machine; verify FreeCAD there after the build and `apk upgrade`).
- dinit-services r26 + base r11: `consolefont` (Terminus on the framebuffer console, udev rule, `/etc/consolefont.conf`); for John's 80x25 wish. Untested under SELinux.
- dksh 0.14.0 r3: `profile.dksh` sources `NAME.dksh` and imports the `NAME.sh` snippets of `/usr/lib/profile.d` and `/etc/profile.d` (dkde-session needs it); both directories are made by the package; r2 (the `split` fix in dkshrc.dksh) is part of it. The dksh session will move this into 0.16.0-alpha.1 (docs/PLAN-hardening.md section 19 there).
- dkconsole 0.7.0_rc8; documentation-audit releases: util-core 0.6.2, util-unix 0.8.2, util-terminal rc7, dkman 0.7.5, dklilo rc6 (never booted on hardware), dkfreeze rc3 (moved from rc1 without asking: revert if unwanted), dkinstaller rc19.
- dkbuild: `-h/--help`, `help [CMD]`, `CMD --help` (src/help.zig, tests/help.dksh, tests/manpage-check.dksh); man pages dkbuild(1) and package.toml(5) audited (`70d1f4f7`, `bb172582`).
- dksysconf repo (`/stuff/git/dksysconf`): rc.8 committed and tagged locally (`v0.1.0-rc.8`), NOT pushed. After the user pushes and releases: switch packages/d/dksysconf to rc.8 (sha256 of GitHub's archive) and drop `patches/selinux-relabel-rule.patch`.

**OS docs audit (this entry):** docs/os pages updated and copied into fenriros-doc r10: new `alternatives.md` (dkalternatives, go/gccgo, gcc-links, how it works, recovery), `console.md` (console font), `shells.md` (profile.d reaches dksh now, with its limits), `initramfs.md` (`-d DIR` for dinit and the `=` trap), `dkbuild.md` (help), `tools.md` and `README.md` (links). Full pass done afterwards (same day): selinux.md (the installer defaults to enforcing since dkinstaller rc.14, labels now come from an apk trigger and the dksysconf `selinux-relabel` task), kernels.md (initramfs by kernel-keep, ADD_INITRAMFS), boot-loader.md, filesystems.md (snapper is packaged, not set up), installing.md, hardening.md, wsl2.md (a garbled sentence), and docs/known-issues.md (three stale items). Read and checked with no change needed: updating, flatpak, repository-iso, milestones, dual-boot, documentation, recovery (the static-tool list was checked on the test machine: all as listed; bash there is r7 and still static, r8 makes it dynamic, so the page is right for the world run), manual-install (key commands and package names exist; its steps were NOT run). Not rewritten: docs/roadmap.md (a dated snapshot, 2026-11-25/12-05), docs/install.md and the other design notes at the top of docs/. Open for the docs: Lomiri and the buildpc/buildserver/container images are not in installing.md's ISO list (decide which are public).

**Open:** examples in alternatives.md were checked with `--root` on a scratch tree, not on a live system; the `HOOK` run and the apk-ownership check of `dkalternatives` are untested live. Test machine <test PC address> may be broken freely (password is the user's; not stored). dksysconf rule that runs `dkalternatives update` when /usr/bin changes is not written. Memory notes still say gcc15 in places (gcc is 16, `/usr/lib/gcc16`).

## 2026-12-13 14:00: ISO done, Brave resumed

Boot test: 64 of 64 passed on out/archive/dkde-devel-20261213-1327.iso (for John; dksh 0.14.0 comes with apk upgrade, it is built in repo/). Brave resumed with `contrib/heavybuild.sh --reuse-root brave` (unit dkheavy, log work/heavy.log, written when it ends; ninja state in work/brave/root/build/chromium-*/out/Release/.ninja_log). Next: fix every FAILED step in one batch, then code-oss, electron, kdenlive, then the monitored dkworld run. winlab and thefuck fixes still unbuilt.

## 2026-12-13 13:30: the ISO for John

`out/archive/dkde-devel-20261213-1327.iso`: made after `pkg qemu`; tests/iso-check.sh 22 of 22 passed (the five qemu libraries' main packages were added to the image's main-package list first). Boot test running as unit `dkisoboot` (`work/iso-boot.log`). dksh 0.14.0 recipe is committed but NOT built (the ISO has 0.13.0). winlab and thefuck: fixes unbuilt. Then brave `--reuse-root`.

## 2026-12-13 11:50: wave stopped, ISO first

The user: the goal is a fixed dkde-devel ISO for John, then the daily drivers. `dkupdate` (KDE dependents wave) was stopped on purpose; kate/ark are only wanted by desktop-plasma (images/kde.toml). Unit `dkimage` now runs `pkg qemu` (work/qemu.log) then `image --date images/dkde-devel.toml` (work/image.log). Still failed/queued from the wave: winlab and thefuck (recipes fixed, unbuilt). Afterwards: brave `--reuse-root`. The rest of the wave belongs to the next world run.

## 2026-12-13 08:00: dksh 0.13.0 is out; wave running

dksh 0.13.0 recipe committed (login scripts migrated with `dksh fmt --migrate`, split -> text.split), enqueued in `dkupdate` with xlibre-xserver r4 and dkde rc13. User unit `dkimage` waits for `dkupdate` to end, then runs `dkbuild image --date images/dkde-devel.toml` (log `work/image.log`). After the image: daily drivers (brave `contrib/heavybuild.sh --reuse-root brave`, code-oss, electron, kdenlive), then the monitored dkworld run. Watch: `less -R +F work/update.log`.

## 2026-12-13 plan after the green flag from dksh

xlibre-xserver r4 (-Dxfbdev=true) is in the tree, dkde rc13 recipe is committed, dkde-devel image has qemu, qemu-system-x86, edk2-ovmf, ydotool, xdotool. Wait for dksh's release notice, bump dksh, run the update wave (enqueue dksh; the pass picks up xlibre r4), then `image dkde-devel`, then resume the daily drivers: `contrib/heavybuild.sh --reuse-root brave` (kept tree intact), code-oss, electron, kdenlive, then the monitored dkworld run.

Read this first if the session or the computer died. Everything below is committed on `new-build-machine` (nothing pushed; the user has not answered about pushing).

## Status 2026-12-13 03:40
- The dkde-devel ISO is done: `out/archive/dkde-devel-20261212-2328.iso` (1378 packages; no qt6ct, kvantum or kconfig/kguiaddons/kiconthemes). `tests/iso-check.sh` 22/22, `tests/iso-boot.sh` 64/64 boot checks (log in the session scratchpad; reports beside the ISO). Not tested: install, Secure Boot, hardware.
- `dksh` 0.12.0 recipe bumped (commit 83e455ac, release, sha matches SHA256SUMS), unbuilt.
- Brave r3 is building NOW: unit `dkheavy` (`contrib/heavybuild.sh --reuse-root brave`, started 03:36, log `work/heavy.log`, written when the package ends; watch `work/brave/root/build/chromium-157.0.8103.79/out/Release/.ninja_log` grow). `--reuse-root` skips the patch and setup steps in the kept tree (setup is not idempotent). On failure the log lists every FAILED step (`ninja -k 0`). Next: read the failures, fix the recipe (a setup/patch change needs a clean build: remove `work/brave` first), rerun; then code-oss, electron, kdenlive; then `dkworld`.

## 2026-12-13 07:00: Brave paused for the X11 fixes (the user asked for them on the laptop)
- Stopped `dkheavy` (Brave's ninja state is kept: `contrib/heavybuild.sh --reuse-root brave` continues; its log had no FAILED line when it was stopped, ~84000 steps done).
- Unit `dkupdate` (started by me at the user's request) builds: phase 1 `work/update.log` (xauth, xinit, xlibre-xserver r2 + its drivers, dkde rc12 trio, dksh 0.12.0, dkscripture, code-oss-dksh, fish, zsh, brush, grype, ..., the new small packages), phase 2 `work/update2.log` (hotspot, qemu; the user dropped godot and betterbird from this run: nothing depends on them). Then: `tests/serve-repo.sh start` and the laptop (192.168.1.175) runs `apk update && apk upgrade --available`; test the X11 session (xauth, /tmp/.X11-unix, Xwrapper.config needs_root_rights = yes: untested), report to the dkde session. Then resume Brave.
- The uncle uses Xorg: the ISO will be rebuilt for the X fixes.

## Running now (started by the user 16:22)
- systemd user unit `dkbuild-iso`: `dkbuild pkg --keep-going <249 image recipes> && dkbuild image --date images/dkde-devel.toml`. Watch: `journalctl --user -u dkbuild-iso -f -o cat | less -R +F`. Stop: `systemctl --user stop dkbuild-iso`. It holds `work/dkbuild.lock`: `pkg --dry-run` and other builds are refused while it runs; `check` and `fetch` work.
- At 22:09 it was on qt6-qtdeclarative, no failures this run. New ISO lands in `out/archive/dkde-devel-YYYYMMDD-HHMM.iso` (the 14:38 one is the old one); `logs/x86_64/last-run.txt` is rewritten at the end.
- Image change 2026-12-12 evening (read by the image step when the pkg step ends; the build was not stopped): `desktop-dkde-qt` is `unwanted`, kconfig/kguiaddons/kiconthemes left the main-packages list. Check that the ISO has no qt6ct, kvantum or kf6 libs (apk may or may not honour `!desktop-dkde-qt` for an install_if subpackage; untested).
- Contents: llvm r13 (no GCC-named crtbegin links), zig r17 (libc-detection patch, tested), XLibre with nouveau + intel drivers, dksh 0.11.0, dkconsole rc6, dksysconf rc7, dklilo rc4. bash r7 and linux-headers 7.3.6 are held on purpose (commit 0255e250) until John's ISO is built; `git revert 0255e250` re-applies bash r8 and headers 7.3.8 (full-tree rebuild wave, so not during a run).

## The user's standing orders for what comes next (authorised 2026-12-12; memory `project-daily-driver-after-iso`)
1. When the unit ends: `tests/iso-check.sh` and `STALL_RETRIES=3 tests/iso-boot.sh` on the new ISO (QEMU tests were approved), report.
2. Rebuild `zig-out/bin/dkbuild` (`zig build`; do it only when no unit is running: the ISO unit's second command, `dkbuild image`, would run the new binary). It adds `pkg --reuse-root NAME` (commit 105d2332). It was compiled and its argument checks tested, but never run on a build.
3. Read brave's `setup` for anything that deletes `out/` (that would defeat `--reuse-root`), then `contrib/heavybuild.sh --reuse-root brave` (unit `dkheavy`, MemoryMax=25G, oomd off for it, log `work/heavy.log`). The kept tree `work/brave/` (39 GB, from the r3 run stopped 13:20) is what it continues in. Brave r3 carries the tor_control.h fix (r2 died at step 50483 of 60670 on it); the recipe now runs `ninja -k 0`, so one pass lists every failure: `grep FAILED`. Fix all, rerun with `--reuse-root`.
4. Then code-oss, electron, kdenlive (the daily-driver list in the older sections below), one heavy build at a time.
5. If they all build: `world --keep-going --color=always` in its own user unit `dkworld` (OOMPolicy=continue, memory cap below the 30 GB RAM, ManagedOOMPreference=omit; a setsid job shared the terminal cgroup and an OOM kill took it all, 2026-12-11). Fix recipes in batches as they break, for the next run; do not restart per failure. A `base-files` change forces a whole-tree recheck: warn the user first. Commit as you go (the user said so); do not push, do not post.

## Also done today (all committed)
- Bumps: the user's projects (dkconsole rc6, dkde/dkde-wm/dkde-compositor rc12, dksysconf rc7, dklilo rc4, dkscripture 0.4.0, winlab beta2, code-oss-dksh 0.11.0), linux r2.
- New recipes, NOT built: `python-pyte`, `thefuck` (master commit; needs the distutils patch; untested on Python 3.14), `flamegraph` (FlameGraph master commit, perl+awk scripts; perf, git, perl already existed).
- Fixes: libiscsi r2 (removes `.la` files that list a missing `.la`; root cause is libidn2/curl shipping them), qemu r3 (mkdir before the mv; its firmware subpackage paths are still untested), llvm r13 and zig r17, `tests/iso-boot.sh` (dksh 0.11.0 rejects `\[` in double quotes), `tools/source-of.sh NAME` (finds a package's source in `cache/sources`; `-x DIR` unpacks).
- After the dkde-devel ISO: the user builds `dkde dkde-wm dkde-compositor` rc12 into `repo/` only (the repo ISO is the update test; memory `project-update-test-dkde-rc`). Also unbuilt: python-pyte, thefuck, flamegraph, qemu r3, libiscsi r2.
- Zig issue (ziglang/zig#36919, Codeberg): the patched zig built dkconsole and dksh in a sandbox with the crtbegin links hidden. The reply is a draft the user posts themselves; drop the line about running the patched Zig in the build root unless it is true by then.

## Not committed (not mine)
Release bumps by the user in the working tree (gcc, ghc, grub, ladybird, librsvg, linux-lts, llama-cpp, ltrace, rav1e, strace, thunderbird, wget2, whisper.cpp, zfs). Leave them unless asked.

## Open questions for the user
Push the unpushed commits? Move `tests/serve-repo.sh` to `tools/`? Check the live user's groups on the ISO? Fix the i3 failures (xcb-util-xrm, yajl, dmenu; "not in this build")? A `realtime` group needs a base-files bump. A memory monitor for `contrib/` was offered, not taken up.

# Handoff (2026-12-09): test ISO with the pre-releases; recipes held for the rebuild

- ISO `out/archive/dkde-devel-20261209-0616.iso`: dkconsole 0.7.0-rc2, dkde 0.3.9-rc7, dkinstaller 0.0.9-rc.16, util-terminal 0.1.0-rc.2 (all pre-releases the user opted into; util-terminal rc.3 is out, not taken). Its standard tests were still running when this was written (check `t.log` in the session scratchpad, or rerun `tests/iso-*.sh`).
- `libgphoto2` r2: the curl package ships `/usr/lib/libcurl.la` listing a `libcares.la` that nothing ships, which stops libtool; the build root's copy is removed. The real fix (drop the .la in curl) rebuilds everything that uses curl: left for the user.
- dksysconf 0.1.0-rc.5 is released (pre-release on GitHub, tested as root in a VM). The dkbuild recipe still ships rc.4: bump it, add triggers `/usr/lib/dkinitramfs`, `/usr/lib/dkinitramfs/hooks/*`, `/usr/share/plymouth/themes/*` and the notice lines.
- Written, NOT built (the user holds the rebuild): util-core 0.5.0, util-unix 0.7.0, dkman 0.7.3 (licence GPL-3.0-or-later); linux-pam r2 (-Dselinux=enabled), openssh r9 (--with-selinux), linux-pam-base r2 (pam_selinux, `optional`, ssh stack only); dkinitramfs r8 and live-initramfs r11 (the kernel's leftover arguments, such as `single` and `--quiet`, now reach the real init; test `args` in `tests/initramfs.sh`, not run yet).
- Audit of hardening (all 5151 packages, newest builds): PIE 94%, RELRO 96%, BIND_NOW 94%. Without RELRO: Go and Dart programs, guile, aisleriot. Not PIE: GCC toolchains, ghc, fpc, incus, dkde and util-terminal (Zig). The user was asked whether to add PIE and -fstack-clash-protection to the defaults at the full rebuild.
- Open: snapshots (design in dksysconf's spec section 15; the installer rc.16 makes the layout); LVM thin / XFS snapshots after; the ZFS service must mount /var/log before anything logs; `dksysconf snapshot` must detect the layout; services to /usr/lib/dinit.d.

# Handoff (2026-12-08, evening): no busybox, RAID/LVM/btrfs roots

- ISO `out/archive/dkde-devel-20261208-2210.iso` has no busybox (system or initramfs) and passed: 22 file checks, 72 install checks, 64 boot checks, enforcing reboot and poweroff. It has dkinstaller rc.14.
- `dkinitramfs` r7: dash and the real tools, `--modules host`, hooks in `mdadm`/`lvm2`/`btrfs-progs`. QEMU tests: `tests/initramfs.sh`, `initramfs-luks.py`, `initramfs-storage.sh`, `live-initramfs.sh`.
- `dkbuild --twice` builds each package a second time and compares (off by default).
- Committed but not built: `dkinstaller` rc.15 (next ISO; its session asks for second-disk, blank-disk, NTFS and ZFS-/home install tests).
- `dksysconf` has `configs`, `restarts`, the `initramfs` task and the snapshot design (spec 13-15), committed in its repository with no release tag: the package is still rc.4.
- Next, in order: rc.15 ISO and those tests; dksysconf as root in a VM; `dksysconf snapshot` (btrfs, ZFS; ZFS /var/log ordering first); services to /usr/lib/dinit.d; dkconsole and dkde pre-release tests; then LVM thin and XFS snapshots.

# Handoff (2026-12-08): encrypted and ZFS installs work

- ISOs `out/archive/dkde-devel-20261208-0549.iso` and `dkde-devel-cli-20261208-0553.iso` (dkinstaller rc.13, `dinit-services`
  r24) passed the standard tests: install 72 and 18 checks, boot 64 and 59. The first CLI boot run had one UEFI USB boot of
  five without a login prompt (cause not seen); the rerun passed.
- Installed in QEMU with no workarounds: ZFS (with a desktop login under enforcing), public-key encrypted ext4, plain ext4;
  labels right, `dksysconf check` clean. What is not checked: `docs/os/initramfs.md`.
- Not built: `fenriros-doc` r5 (this text's handbook page), `msedit` r5 (dksh highlighting; recipe not committed).
- Open, minor: under enforcing, `restorecon` is refused a read of `/dev/null` early in boot. The desktop session runs in
  `xdm_t`, which only logs: SELinux does not confine it.
- Waiting for the user: whether to build and boot-test dkconsole 0.7.0-rc1 (asked by its session; a pre-release).

# Handoff (2026-12-06, before moving the computer)

Read this section first.

## State at shutdown

- **Nothing is building.** The world is stopped, on the user's instruction (2026-12-06): do not restart it unasked.
- All work on `new-build-machine` is committed and pushed.
- Good ISOs, both with dkconsole 0.4.0-rc3 and boot-tested in QEMU (BIOS, toram, UEFI):
  `out/archive/dkde-devel-20261206-1647.iso` (64 checks passed) and
  `out/archive/dkde-devel-cli-20261206-1649.iso` (59 passed, after 3 retries of the known pre-loader firmware stall).
  Not checked: real hardware, Secure Boot, installing, what the dkconsole screens look like.

## After the move

- **Done 2026-12-06:** this PC is now `<dev PC address>`; the images, `tests/serve-repo.sh` and `docs/os/updating.md` use it. Start the
  server with `tests/serve-repo.sh start`. The ISOs in `out/archive` still carry the old `.0.160` line. The ISP static IP is not usable
  yet: the gateway's WAN address is `100.82.30.223` (carrier-grade NAT).

- Two drives are needed: `/stuff` (btrfs; the checkout and `repo/`) and `/mnt/dkbuild` (ext4, NVMe; `work/`,
  `out/`, `rootfs/`). `ls repo out work` shows whether both came up.
- The LAN package server does not come back by itself. It was
  `cd /stuff/git/dkbuild/repo && python3 -I -m http.server 8080 --bind <dev PC address>`. The devel images have
  `http://<dev PC address>:8080/x86_64/Packages.adb` built in: if this PC gets another address, either reserve the old
  one on the router or change `repositories` and `target_repositories` in the devel and wsl images and the test
  machines' `/etc/apk/repositories`.
- Scripts in `work/` named `*-then-world.sh` or `retry3.sh` end by starting the world. Do not reuse them.

## Evening of 2026-12-06: recipe fixes and the WIP merge (nothing built, not committed)

- Current ISOs (new LAN address; they have none of the changes below): `out/archive/dkde-devel-20261206-1923.iso` (64 boot
  checks passed) and `out/archive/dkde-devel-cli-20261206-1926.iso` (59 passed, one firmware stall retried). The older
  untagged ISOs were removed; the tagged ones and dkrescue.iso are kept.
- Fixed after their failures: dtc r12, fish r3, fritzing r2, evolution-data-server r3, abiword r5 (it stopped partway:
  expect more), boost r6 with ardour r8 (boost rebuilds its dependents). git-annex and hledger had been fixed already;
  blender's log is empty (the build was cut off).
- Not touched: electron, brave, betterbird, dj64dev (its 32-bit ncurses probably needs a 32-bit libc, which the
  i686 wrappers do not have: not confirmed).
- Also (not built): KDE and Lomiri start PipeWire (desktop-plasma r2, lomiri-session r2); greetd r3 loads
  pam_gnome_keyring; quickshell r2 has its crash handler (cpptrace now unwinds with libunwind); new libshumate, and
  granite r3 builds its demo; aubio r2 reads media through FFmpeg again.
- The login screen is now the dkde-greeter subpackage (dkde r2) and greetd depends on it, not on dkde (not built).
  To check on the first boot: the greeter on labwc without DKDE installed (the non-DKDE desktop images).
- Consoles (decided by the user, not built): the boot service starts only tty1; tty2 to tty6 are links in boot.d
  (dinit-services r19). `console = "dkconsole"` now links dktty2 to dktty6 there instead of rewriting the tty files, so
  images need dinit-services r19 first. `zig build test` passes; no image or boot test run yet.
- For dkinstaller: tty1 should stay fixed. Its markTtySwaps makes it switchable because dktty1 exists, though no boot.d
  link controls it. Its services.d presets were being written by another session; dkbuild ships no such file.
- A system installed from an earlier devel ISO keeps its rewritten tty2 to tty6 (they still run dkconsole after upgrading).
- Consoles in dkde and fenriros, as in the devel images: agetty on tty1, dkconsole on tty2 to tty6. Ladybird's terminal
  mode needs Kitty graphics (dkconsole and dkde-term have it, agetty's console does not).
- Ladybird is in the dkde, dkde-devel, dkde-devel-cli and fenriros images, with `ladybird --headless=terminal` in their
  /etc/issue texts. **These images cannot be made again until ladybird and its libraries are built.** Not yet the
  default browser.
- 35 recipes moved from wip/queue to packages/; what stayed and why is in wip/queue/README.md.

## Afternoon of 2026-12-07: encryption, ZFS, splash, text boot (committed and pushed through f9c573f5)

- **Next ISO waits for dkinstaller 0.0.9-rc.11** (the user: "Don't build the next iso until we get a new rc canidate for the installer"). The installer session is writing encrypted root, ZFS root and the
  text-login choice, and will send version and sha256. Then: update the recipe, build both dkde-devel images, run the ISO tests.
- Built: linux 7.3.6-r10, linux-lts r5 (boot logo, BLK_DEV_RAM), zfs 2.4.5-r2, dkinitramfs r6, cryptsetup r3, plymouth r2, dinit-services r23, selinux-policy-targeted r8, dksysconf rc.4,
  util-core 0.4.0, util-unix 0.6.0. fenriros-doc needs a build for the new handbook pages.
- The image lists have cryptsetup, cryptsetup-initramfs, plymouth, zfs and zfs-initramfs (ZFS on the ISO: the user's yes). Asked of the installer: remove zfs from installs that do not use it.
- To test on the next ISO: `fenriros.text` (the -text entry), the splash on an installed system and under enforcing (plymouth-quit talks to a daemon started before the policy), ZFS on a full
  install (rootfscheck runs fsck on a dataset name), `dksysconf utils use zig` on a machine.
- Open: no splash on the live ISO (live-initramfs runs no hooks); firewall fix needs `apk upgrade linux` on the test machine (not confirmed).

## SELinux and the ISOs, 2026-12-07

- Built: selinux-policy-targeted r7, dinit-services r22, elogind r10, openssh r8, dksysconf 0.1.0-rc.3, dkinstaller
  0.0.9-rc.10, dkconsole 0.5.0, linux r8. ISOs: `out/archive/dkde-devel-20261207-0911.iso` and `-cli-20261207-0913.iso`.
- r7: enforcing, reboot and power off hung with every service stopped (`init_t` may not `share` with
  `unconfined_service_t`). Found and checked in a QEMU install switched to enforcing; `tests/iso-install.py` does not boot
  enforcing yet (worth adding, with a `loginctl reboot`).
- Left in an enforcing boot: restorecon reading /dev/null before it is labelled (harmless). xdm_t and local_login_t
  are permissive until pam_selinux.
- Test machine .157: reinstalled from the 0911 desktop ISO on 2026-12-07, enforcing, desktop login works.
- OPEN: firewalld is broken there (`firewall-cmd --state` says failed; python-nftables "No such file or directory", then
  the stock configuration fails the same way), although the service shows as started. Suspect a missing kernel nftables
  option; not investigated. The VM test only looked at the service.
- Not built: linux-lts r4, openrgb, hidapi-hotplug, quickshell r2.

## ISOs of 2026-12-07 (built from the packages of that night)

- `out/archive/dkde-devel-20261207-0024.iso` (22 file, 64 boot checks passed) and `dkde-devel-cli-20261207-0050.iso`
  (22 file, 59 boot checks). Ladybird, consoles in boot.d, installer rc.9, SELinux fixes. NOT tested: installing,
  real hardware, Ladybird running, an enforcing boot. The four superseded ISOs were deleted.

## Test machine, 2026-12-06 late (<test PC address>, installed from the new devel ISO)

- It could not reach the package server: firewalld on the build PC refused port 8080 (opened since; not retested from the test machine).
- ping was broken (iputils r2 fixes it, in the 12-07 ISOs; not tried on a machine).
- firewalld on it is in a failed state: "python-nftables failed ... No such file or directory" while loading its rules,
  also with the stock fallback. The refused rule is not found: syslog cuts the ruleset off. Next: run firewalld by hand
  with --debug there (changes its firewall state; ask first).
- nftables, sndiod, dktty8 and dktty9 are enabled though the image's service list does not name them (ticked in the
  installer? not checked).

### SELinux on the test machine (with the dkinstaller session)

- Written, not built: selinux-policy-targeted r3 (path aliases, dinit/elogind labels, rebuild on upgrade), dinit-services
  r19 (relabel /dev, /run, /tmp; selinux-dev), selinux-python r3.
- OPEN: an enforcing boot still hangs before dinit's first line. Likely (not proven): dkinitramfs loads the policy
  enforcing and its own /init may no longer run busybox (AVC execute_no_trans, kernel_t on root_t). dkinstaller proposes
  loading permissive and having the selinux service switch to enforcing; the alternative is one allow rule in fenriros.te.
  The user chose the allow rule (written, untested). The dkinstaller recipe is on 0.0.9-rc.9
  (fetched, not built).
- 2026-12-07: dkinstaller tried the rule on the test machine (CIL module): no kernel_t denial left in a permissive boot.
  NOT yet tried enforcing (the user picks a boot entry for it). New AVC to watch: system_dbusd_t capability dac_override,
  which could stop dbus under enforcing.
- Services, agreed with dkinstaller: tty1 fixed, the live disc's boot.d is the preselection, services.d only an override.

## Written on 2026-12-06 and never built

- Chawan, Browsh (terminal browsers), rbw (Bitwarden CLI).
- Ladybird 2026.49.1 with 14 libraries.
- COSMIC 1.12.0 (41 recipes including dependencies).
- `desktop-lxqt`, and live images `dkde`, `hyprland`, `lxqt`, `kde`, `lomiri`, `cosmic` (`images/*.toml`), on the
  system of `images/fenriros.toml` plus KeePassXC, LibreOffice and VLC. Unbuilt recipes per image, estimated:
  dkde 11, hyprland 39, lxqt 50, lomiri 86, kde 125, cosmic 9 plus COSMIC's own.

## Next, as the user asked

1. Ladybird becomes the default web browser, Firefox stays installed. It needs a first build (the user starts
   builds, or says to). Not yet added to any image.
2. Normal (non-devel) ISOs per desktop; get `dkde` working first and use it as the template.
3. Chawan is in the dkde, hyprland and lxqt images; the user wanted to try it first.

## Open problems and decisions

- Login screens (decided by the user, 2026-12-06; not implemented). The COSMIC image uses cosmic-greeter. When a
  second login manager or greeter is installed, it triggers dksysconf, which asks which one to use (as Debian and
  Ubuntu do): a simple TUI, with a plain-text fallback, which is important. Until then `desktop-cosmic`'s
  post-install script still switches greetd to cosmic-greeter without asking, also on a DKDE machine: replace it
  with that question, and set cosmic-greeter for the COSMIC image itself. To check first: whether an apk script has
  a terminal to ask on; without one (image builds, unattended installs) keep the current choice and say how to change it.
- `greetd` has `dkde` in its rundeps, so every desktop ISO pulls in all of DKDE and the login screen preselects it.
  Move the dependency to the DKDE desktop packages.
- No sound in the KDE and Lomiri sessions: nothing starts PipeWire there.
- The normal images configure no package repository (there is no public host yet).
- greetd's PAM file does not load `pam_gnome_keyring` (COSMIC will ask for the keyring password).
- musl bug, not fixed: a static Zig program that grows a buffer through `std.heap.c_allocator` faults in
  `malloc_usable_size` (musl with mimalloc; dynamic linking is fine). dkconsole works around it in rc3.
- dinit gives up on a text console after about 4 quick restarts, before dkconsole's own fallback to agetty can act.
  A longer restart delay or limit in our tty services would fix that: awaiting a decision.
- Failing and parked: abiword (old C++ against current libc++), ardour, dj64dev, brave, betterbird (rustc runs out of
  memory), electron. Fixed but not rebuilt-checked in a world: boxed-cpp, reflection-cpp, dbus-cpp, discount, bup,
  biometryd.
- WSL import error: still needs the exact error text.
- The dkconsole session was gone before it could be told that rc3 passed on the ISOs. Old dkconsole-debug and
  dkconsole-master packages are still in `repo/` (their recipes are removed).

---

# Handoff (2026-12-05, before the new world)

(Older: see the newer section above.)

Changed since then, all on `new-build-machine`, none of it built yet: dksysconf 0.1.0-rc.2 (colour, `--color`, `NO_COLOR`),
`dinit-services` r18 (`selinux` service), `dkinitramfs` r3 (SELinux hook), `selinux-policy-targeted` r2, `rust-bootstrap` r2
(provides `so:libgcc_s.so.1`), nine recipes with wrong hostdeps, `images/fenriros.toml` (now the dkde installed system;
the build machine's is `images/buildpc.toml`). New tools: `dkbuild pkg|world --dry-run`, `contrib/stage2-simulate.sh`,
`contrib/repro-check.sh` (+ `pkgcmp.py`). New page: `docs/os/selinux.md`.

Order: `dkbuild world --dry-run` (log in `work/preworld.log`), fetch what it lists, start the world with `--color=always`
in the `dkworld` unit; then boot-test the dkde-devel ISO (`tests/iso-install.py` checks dksysconf and SELinux: the first
real-root run of both), then `contrib/repro-check.sh` on firefox, emacs, Qt. Details: `docs/known-issues.md`.

---

# Handoff (2026-11-27, the audit's fixes and the other session's work are merged)

Read this section first.

## What changed

An audit of dkbuild, its tests and the recipes found about 124 distinct problems; all are fixed on
`new-build-machine`, one commit or small group at a time (`docs/bugs/`, ignored by git, has the reports and
`PROGRESS.md` what each fix was checked with). SPEC.md, the manpage and docs/install.md describe the new behaviour.

Behaviour that is new:
- `pkg` builds more: whatever goes into the build root of anything it builds.
- One `pkg`, `world` or `prune` per tree at a time. `prune` refuses while anything fetches or builds, or when a
  recipe does not load.
- A repository disc stops on recipes with only older packages (`unbuilt = "skip"`); `import.sh` wants a trusted key.
- `import-cbuild` replaces a draft only with `--force`.
- Snapshot scripts run in the sandbox (Brave's and Electron's need `nodejs` built first).
- Library interfaces include symbol versions; input hashes include links and executable bits. Old records are still
  accepted.
- Snapshot pins of brave, electron, dotnet and dart name full commits and checksums: update them with the version.

## Not verified

- **Most changed recipes are not built.** A test build in a scratch tree built the packages for fusermount3's setuid
  bit, the new pc: provides, cglm, links, openvpn, screen, mandoc, cpio, dialog, lpeg, cronie, dbus, shadow,
  policycoreutils, nethack and ggrep (their contents were not inspected one by one). `bsd-games` failed there; its
  fix has not been built. `rpi-imager` (new) is not built. Firefox, thunderbird and betterbird no longer pass
  `--disable-hardening`: if one of them now fails, look there first.
- No real disc set was made or imported. No real Gradle, Maven or NuGet restore ran.
- Of the snapshots, only git ones were remade (six, all matching); brave, dart, dotnet, electron, euro-office and
  scratch-media were not. .NET's `prep-source-build` still downloads things dkbuild does not pin.
- `contrib/worldloop.sh` was not run. Entries already in the crate, Zig, Maven and NuGet stores are not re-checked.

## Next

1. **Full rebuild from an empty repository** (planned): back up `repo/` first, no `--force`. Before it,
   `dkbuild upstream --refresh` and bring in updates: security first, no pre-releases, hold major toolchain and
   language versions, OpenSSL stays on 3.5 LTS, linux-headers follows the kernel.
2. Profile-wide hardening flags (stack protector, full RELRO) rebuild everything, so the full rebuild is the time to
   decide on them. So far only the packages with setuid programs have them.
3. After the release: a base image generated from our own repository, then stage 2 build roots (docs/roadmap.md).

## The merge and the checkout on /stuff

On 2026-11-27 all of the other session's commits (up to its 82c91d37: grub, dklilo, dkinstaller, the dkde-devel and
dkde-devel-cli images, firefox 161, install triggers for the glib, mime and desktop caches) were replayed onto
`new-build-machine`, and `/stuff/git/dkbuild` was moved to it. Its old state is the local branch
`backup/before-audit-merge-2026-11-27`. v0.0.1 does not include this merge. `tests/run-all.sh` passed on the merged
tree (one test skipped by design); `check` passed; `outdated` against the built records reports nothing.

- screen is r3: both sides had made an r2, and the built one lacks the audit's `files/screen.conf` fix.
- firefox is r2: the built r1 had `--disable-hardening`. It has not been built without it.
- `out/dkde-devel*/*.iso` (2026-11-26 evening) were built before the merge. Claude did not boot them. GRUB's boot
  test is in docs/packbug/grub.md.

The fixes were made in a temporary clone on the home drive, deleted on 2026-11-27; work from `/stuff/git/dkbuild`.
The build directories are links to /mnt/dkbuild again, but `tests/` writes its trees on /stuff, where sandboxes once
sat for 10 to 25 minutes flushing to disk (2026-11-25): the test suite may be slow or seem stuck there. Run from
/stuff on 2026-11-27 it passed, in 31 minutes.

## 2026-11-27: `-libs` depends on its main package; repository ISO tried

- New in dkbuild (SPEC.md 5.7): `-libs` depends on the main package when that holds files the libraries could need.
  `!libs-main` opts out (llvm, libtool, ffmpeg, cups, unbound, mariadb, postgresql). By a survey of the repo, 301 of
  580 packages with a `-libs` gain it (before the opt-outs), **only once rebuilt**. `tests/libs-main.sh`; the full
  suite passed before the opt-out recipe edits (31 minutes from /stuff).
- Both dkde-devel images also list sane-backends, libheif, libmbim, libqmi and openal-soft. Keep the long list of
  main packages there until an image of rebuilt packages works without it, then trim it.
- A rebuild from an empty repository can publish changed packages under the same release. Tried with dummy packages:
  `apk upgrade` skips those; `apk upgrade --available` takes them and their new dependencies (it can also downgrade:
  `--simulate` first; not tried with real rebuilt packages or an incomplete repository).
- `out/fenriros-repo-test/fenriros-repo-test.iso`: a repository disc made from the recipes of 82c91d37 (they match
  the builds), without 13 recipes never rebuilt at their version. On an unpacked dkde-devel system (not booted):
  `import.sh`, `apk update` and adding the five packages above worked. Today's recipes would leave 94 recipes out.
- The `useradd` warning about /usr/bin/nologin in image logs: shadow r7 lacks the link; r8 has it (not built).

## 2026-11-27: the development toolchain, and stage 2 step 1

- Compile tests in the unpacked `out/dkde-devel-cli` ISO (not booted; the desktop ISO's log lists the same missing
  packages): zig and a plain C program with `gcc-15` worked. clang, clang++, CMake, rustc, cargo, static links and
  anything linking `-lm` failed (`g++-15` too). `base-devel` lacked llvm-libcxx-devel; musl's empty `libm.a` and
  the like were in musl-static; libc++.a and libunwind.a in llvm-static; there was no `cc` or `c++`; `rust` did not
  depend on `rust-libs`, which held the one link rustc loads its library by.
- Fixed in the recipes, **none built**: `base-devel` r3 lists musl-static, llvm-libcxx-devel and the new
  llvm-libcxx-static; musl r6 has the empty archives in musl-devel; llvm (r8) has `cc` and `c++` in llvm-clang;
  rust r8 `replaces` rust-libs. dkbuild: a link no longer goes into `-libs` without the file it leads to (only
  rust was affected, of 580), and a build root gets what a `-static` depends on. The ISOs need rebuilding after
  the packages.
- On a system installed from the old images: `apk add llvm-libcxx-devel musl-static llvm-static rust-libs`, then
  `ln -s clang /usr/bin/cc` and `ln -s clang++ /usr/bin/c++` (tried in the unpacked ISO). `g++-15` programs need
  `-static` or `-Wl,-rpath,/usr/lib/gcc15/lib`, as the gcc recipe says. With dummy packages: after the rebuild,
  an upgrade that left an old musl-static in place beside the new musl-devel stopped on a file conflict; upgrading
  both worked. So upgrade the whole system.
- Stage 2 step 1: `dkbuild image images/container-build.toml` and `bootstrap-root --dest` work unchanged, tried in
  `/mnt/dkbuild/stage2-tree` (its `repo/` and `rootfs/dkrescue` are links to the real ones). The root made from
  today's packages passes `bootstrap-root`'s check, runs zig and takes `apk add` over it, but cannot compile C
  until the packages above are rebuilt. It also lacks `file`, `unzip`, `bzip2`, `ps`, `getconf` and `ld`: not yet
  decided which belong in `base-devel`.

## 2026-11-27: the dkde-devel ISOs made again "for now"; the uncle's boot problems

- Both `out/dkde-devel*/*.iso` (made 09:24 and 09:26; sha256 `e7df778c...52bf` desktop, `2b78d8d8...7c1f` cli): every
  main package whose -libs is there, the toolchain packages above, and tree (new recipe, built by the user). Checked
  unpacked, **not booted**: the compilers (cc, c++, gcc-15, rustc, cargo, zig, CMake), tree, the boot files,
  `dinit-check`, no -libs without its main package. The 2026-11-26 ISOs are kept in `/mnt/dkbuild/iso/*-final.iso`.
- **The tree's dkbuild does not make the same images:** they were made with a one-off copy
  (`/mnt/dkbuild/stage2-tree/dkbuild-cclinks`, only `src/image.zig` differs) that links `cc` and `c++` to clang and
  writes dinit-services r9's `early-filesystems.sh`, `auxfscheck` and `filesystems` over r8's. The temporary lines in
  the two image files, and the one-off, go once the packages are rebuilt (`rust-libs` will then not exist).
- Reported by the uncle, fixed in dinit-services r9 (not built): the boot fsck checked noauto and mounted entries
  (reproduced with `fsck -N`); early boot mounted without looking, and `/dev` under another source name than fstab's
  (`mount -a` then mounts again: reproduced with `mount -f`). `/run/dinitctl` missing: **cause not confirmed**; dinit
  only looks again after a `starts-rwfs` service, so `filesystems` has that option now. On a running system
  `kill -USR1 1` remakes the socket (from dinit's source, not tried). Wanted from him: `findmnt`, `/etc/fstab`,
  `ls -l /run/dinitctl`.
- `hwclock -s` times out on the uncle's BIOS machine too. dinit-services r9 and the one-off now run `hwclock.sh`,
  which tries `--directisa` after a failure. The uncle uses BIOS; **the UEFI problems found in QEMU wait until after
  the world rebuild** (docs/roadmap.md). The boot test scripts are in `/mnt/dkbuild/stage2-tree/qemu`.
- The ISOs were made again with that (09:55, 09:57; sha256 `b0920b8c...d92c` desktop, `cc8d9b25...02e8` cli; these
  replace the ones above). BIOS boots in QEMU: both ISOs, the cli also on q35: nothing mounted twice, /run/dinitctl
  there, no failed service, the desktop's programs run. The `--directisa` fallback was seen to work and set the time
  (i440fx, `rtc_cmos.use_acpi_alarm=1`, which reproduces the timeout). Installing was not tried. The full test suite
  passed before the later boot script and tree changes (24 ok, forgotten-dep skipped by design).
- Asked the uncle to try `rtc_cmos.use_acpi_alarm=0` once from the boot menu (a lead, not confirmed).
- He reinstalls from the new ISO. To update it later: a repository (disc, folder or server) of the rebuilt packages,
  `apk update`, `apk upgrade --available --simulate` first; then `apk del rust-libs`.
- Updates, agreed order: security fixes, then patch releases and the KDE sets, then GCC and chosen others, the rest
  after the rebuild. **LLVM is not to be updated now** (nor flang, clang-tools-extra and the others that share its
  version). `dkbuild upstream --refresh` gave 1129 results (work/upstream/report.txt); no recipe updated yet.

## 2026-11-27: the ISOs' boot loader was the build machine's; the uncle's flashing console

- **dkbuild bug, fixed:** `dkbuild image` ran a bare `dklilo`, so every ISO's boot loader was written
  by the DKRescue root's old one (0.0.1), whatever the image installed. At a BIOS menu its keyboard did nothing
  (reproduced in QEMU; dklilo 418b6bf, in 0.0.5, says it never worked and that disk read errors looked like
  success). It now runs the image's `/target/usr/sbin/dklilo` for `mkiso-images` and `isohybrid`. The UEFI
  `IoError` above was seen with the old loader; not tried since (UEFI waits).
- **New ISOs** (10:50, 10:52; replace all earlier ones): sha256 `f734547b...7c7f` desktop, `57441d9e...e921` cli.
  Package checks passed; BIOS menu Down+Enter boots the `-safe` entry (nomodeset) on both; normal BIOS boots good.
- **Open:** on the uncle's computer, with the previous CLI live ISO, the console flashes between blank and text, the
  login prompt over and over, on other ttys too, and something "looks like" a greeter. Cause unknown; not seen in
  QEMU. The CLI ISO's files enable no greetd and nothing there depends on it. To do: try the `-safe` entry; if it
  still happens, get the ISO's sha256, a photo or video, the graphics hardware, and whether the 2026-11-26 final ISO
  does it too.

## 2026-11-27: security updates, first batch (48 recipes; none built)

- Method: Alpine's secdb (secdb.alpinelinux.org/edge, main and community) matched by recipe name against our versions:
  62 recipes with a fix in a newer version, 17 where Alpine patched our version. Leads, not proof; recipes Alpine names
  otherwise or does not package are not covered.
- Updated, in series where possible (gstreamer 1.28.9, samba 4.23.13, django 5.2.19, libpcap 1.10.7, mbedtls 3.6.8,
  libssh 0.11.5, ruby 3.4.13, valkey 9.1.4; openjdk the `+2` releases, with `--with-version-build=2`; util-linux went
  to 2.42.4, mostly to a version at or past Alpine's fix). Checked: sources fetched, patches apply, source edits still
  match, license files present. **Not built**: configure and compile changes show only in the rebuild.
- **Not confirmed fixed** (not named in the new release's own notes): mbedtls CVE-2026-50580, -90471; libssh
  CVE-2026-59842, -59851; ruby CVE-2026-80212, -80213 (ruby-lang.org names the other four of Alpine's six as fixed
  already in 3.4.12). For the rest, the new version is at or past the one Alpine says holds the fix.
- **Left:** the 17 same-version patches (openssl, sudo, libssh2, avahi, qt6-qtwebengine, ...), and updates that change
  series: ffmpeg 9, incus 7, mbedtls 4, pkgconf 3, giflib 6, gzip 1.15, patch 2.8, gpgme 2.3, libraw, libcdio,
  libvpx 1.16, opencc, uriparser 1.0 and others in Alpine's list that this batch does not name.

## 2026-11-27: security updates, second batch: the "same version" cases (15 recipes; none built)

- Security patches from Alpine added to openssl, libssh2, sudo, libsndfile, openjpeg, rapidjson, tinyxml, heimdal,
  unzip (zip bomb parts 4-7 and its switch), and from its 3.23-stable branch to avahi, giflib and busybox; opusfile's
  from the xiph commit Alpine uses. perl to 5.40.5, patch to 2.8.1. Each patch applies without fuzz after the
  recipe's own, to the cached source; each recipe says where its patches came from. musl already had both fixes.
- Heimdal's CVE-2018-16860 patch applied cleanly **onto a source that already had the fix** and was left out. After
  adding a patch, look for its added code in the unpatched file: applying proves nothing by itself.
- **Open:** avahi CVE-2025-68276, -68468, -68471, CVE-2026-24401, -34933 (not in 3.23's set); unzip CVE-2021-4217,
  CVE-2022-0529, -0530 (Alpine's patches do not apply after ours), and its CVE-2015-7696, -7697 not looked at;
  qt6-qtwebengine's list (not looked at); giflib's two fixed only in 6.x.

## 2026-11-27: Incus 7.7.0, for its security fixes (not built)

- The user: upgrade where the security problems are major; hold ffmpeg 9. GitHub's published advisories for lxc/incus
  read that day: 116, every one with 7.7.0 or earlier among its fixed versions; most are fixed only in 7.x. No 6.x
  release that fixes them all was found.
- Needs Linux 6.12, LXC 6.0, QEMU 8.2, nftables 1.0, dnsmasq 2.90 (met). The recipe now makes the translation
  catalogs first (7.x embeds them; the tarball has none) and leaves the generate-* developer tools out. A 6.x
  server's database is upgraded for good on first start; lxd-to-incus is gone. incus-ui is still 0.22.1: not
  checked against 7.7.

## 2026-11-27: ffmpeg stays on 8.x (held, the user's decision; 9.0 not taken)

- None of the seven CVEs Alpine lists as fixed in 9.0.2 is open in our 8.1.3: ffmpeg.org/security lists
  CVE-2026-30999 as fixed in 8.1.2, and the fix commits it names for the other six (listed under 9.0) reverse-apply
  cleanly to the 8.1.3 source, so their changes are in it. Only those seven were looked at.
- ffmpeg builds against samba (`--enable-libsmbclient`), not the other way round; samba went to 4.23.13 on this day,
  so the rebuild is the first test of that pair. The user: ffmpeg was a pain to get built with it.

## 2026-11-27: security reports that pointed to other series: reviewed

The user's rule: upgrade where the security problem is major; ffmpeg held. Severity from NVD, OSV and GitHub, where
they had one. Nothing here is built.

- **Upgraded:** gpgme 2.3.1 (CVE-2026-129975, high), libraw 0.22.3 (six high, crafted images; 0.21 ended before
  them; its soname changes), libvpx 1.16.0 (CVE-2026-1861, high; soname changes; ffmpeg builds against it), gzip
  1.15 (low, a plain release of the same program). (Earlier the same day: incus 7.7.0.)
- **Not open after all:** ruby (80212/80213: 3.4.13 has resolv 0.7.2; the other four fixed in 3.4.12 already);
  valkey CVE-2026-130822 (NVD: fixed in 9.1.4); libssh CVE-2026-59842, -59851 (GSSAPI key exchange, not in 0.11.5);
  aerc CVE-2025-49466 (open.go takes path.Base of the name); python-jwt (ours is the `jwt` project, not PyJWT);
  libcdio CVE-2024-36600 (reported for 2.2.0; 2.1.0 copies at most the allocated length: by reading the code);
  ffmpeg's seven (above).
- **Kept, still open:** pkgconf 2.4.3 (two medium); giflib 5.2.2 CVE-2026-23868 (medium), CVE-2024-45993 (medium,
  the gif2rgb tool); uriparser 0.9.8 (two, low); opencc 1.1.9 (CVE-2025-15536, low, local).
- **Unknown:** mbedtls CVE-2026-50580, -90471 (not in 3.6.8's notes, not in NVD). **Not looked at:**
  qt6-qtwebengine.

## 2026-11-27: KDE release sets and patch releases (none built)

- KDE: Frameworks 6.32.0 (73), Plasma 6.8.3 (58), Gear 26.08.3 (172). Patch releases: 236 recipes. `dkbuild upstream
  --refresh` gave 1098 results first; LLVM and everything sharing its version left out.
- Checked for each: sources and vendored dependencies fetched, patches apply, licence files (and those the recipe
  installs), old version strings left behind, other sources, the recipe's `sed -i` edits still changing files, go.mod
  and rust-version, one top-level folder in the tarball. A configure or build change shows only in the rebuild.
- **Kept at the old version (37):**
  - a patch no longer applies: grafana, hunspell, ibus, krita, libaec, libetonyek, libmodplug, libopenmpt,
    libphonenumber, lomiri-trust-store, scdoc, tcl
  - a source edit changed or was not checkable, or a bundled source did not move: ldacbt, libcurl-impersonate,
    ollama, openshadinglanguage, orcaslicer, tesseract, uptime-kuma, zaproxy
  - lock file in files/ to be re-made: libera-suite, rocketchat-electron, wasm-bindgen-cli0.2.120
  - other: djvulibre, python-libpass
  - the new source's address was not found or did not download: clojure, collabora-online, dash, dialog, exabgp,
    fortune-mod, freebasic, imagemagick, libreoffice, libstatgrab, r-base, xorriso

## 2026-11-27: dash 0.5.13.6 and GCC 16.2.0 (not built)

- dash: with Alpine's unsigned char fix; the tarball came over HTTP and matched Gentoo's sha512 (fetched over HTTPS).
- **GCC 16.2.0** (the user: the latest). Now `/usr/lib/gcc16` and `gcc-16`, `g++-16`, ...; `profile.zig`, SPEC.md,
  emacs, euro-office, ghdl, hetty, julia, libera-suite and r-base follow. Seed unchanged (Alpine's GCC 15.2). The
  patches are Alpine's GCC 15 set (the recipe says what was dropped and why). **Watch in the build:** the GCC build
  itself (Ada and D bootstrap from 15, patches never built on 16), the subpackage path lists (check against the first
  build's files), ghdl with GNAT 16, and every recipe with `options = ["gcc"]`.
- **Found while doing it:** patch 0035 "applied" with fuzz to the wrong block (uClibc's instead of musl's). The earlier
  update scripts tried patches with fuzz allowed. **Re-checked** all 91 updated recipes with patches (255): four
  patches in openblas, ruby4.0 and wireshark need fuzz. wireshark's lands right (read), ruby4.0's did so before the
  update, openblas's riscv64 one lands right; openblas's 5365.patch is upstream in 0.3.34 and is removed. A search
  of 77 recipes' kept patches for code newly present upstream found none; it misses a fix upstream wrote differently,
  as openblas's was. **For next time:** `patch --fuzz=0`, and read where a fuzzy one lands.

## 2026-11-27: imagemagick 7.1.2.36 and libreoffice 26.8.3.1 (left to Claude's judgment; not built)

- imagemagick: its patch applies strictly. libreoffice: bundled sources matched to download.lst (3 of 35 changed,
  checksums verified), 6 patches strict. With these, 35 recipes of the patch round stay held (djvulibre, libpass and
  the others listed above, less dash, imagemagick and libreoffice).
- **Next in the agreed order:** the user builds the toolchain on DKRescue, a new base image from repo/ is tried, then
  stage 2, then the full rebuild from an empty repository (back repo/ up first).

## Checklist for the new ISOs (after the world build)

The user, 2026-11-27: these have to be in the next ISOs. Build with the tree's own dkbuild; the one-off in
`/mnt/dkbuild/stage2-tree` is then not needed (check that dinit-services and llvm-clang built at the versions below
first), and the temporary lines in both dkde-devel image files go (`rust-libs` will not exist).

- [ ] dinit-services r9: boot fsck skips mounted and noauto; nothing mounted twice; **mounts use `--onlyonce`**,
  late-filesystems skips what is mounted; control socket remade after `mount -a`; hwclock falls back to `--directisa`.
- [ ] **mount helpers in /usr/sbin** (found 2026-11-27: the uncle could only mount NTFS with `-t ntfs3`): ntfs-3g r4,
  zfs r4 (`--with-mounthelperdir=/usr/sbin`), fuse r3, bcachefs-tools r2, rclone r2. libmount searches only /sbin,
  /sbin/fs.d, /sbin/fs (/sbin -> usr/sbin); checked with a stand-in helper. To test on the new image: `mount` an NTFS
  disk without `-t`, and `zfs mount`.
- [ ] Toolchain: base-devel r3, llvm r8 (cc, c++, llvm-libcxx-static), musl r6, rust r8; compile C, C++, static,
  -lm, Rust, Zig in the image. `tree` and `tree-doc` in the lists. shadow r8 (the useradd nologin warning).
- [ ] The boot loader is the image's dklilo (dkbuild, done): check the BIOS menu keys.
- [ ] **`tests/iso-check.sh <iso>` passes** (new 2026-11-27; the user: every ISO from now on has to be good). It
  reads the ISO only: name, label and greetd agree; one kernel, the same file on the disc and in the root, the tree's version, and its modules; boot files equal to the tree's; mount helpers
  in /usr/sbin; the boot loader is the image's; compilers and static libraries present; no -libs without its main.
  Report beside the ISO. Seen to fail on the 11-26 final ISO (old loader, 121 libs) and a misnamed desktop ISO; on
  the 11-27 10:52 cli ISO: boot files, mount helpers, nologin. **Still to write, after the build:** the boot stage
  (BIOS boot and menu keys, services, mounts, hwclock, lsmod, NTFS/ext2/ext4 virtual disks, compiling, desktop vs
  console); the scripts to start from are in `/mnt/dkbuild/stage2-tree/qemu`.
- [ ] **`python3 -I tests/iso-install.py <iso>` passes** (new 2026-11-29): installs in QEMU (BIOS + dklilo on a blank
  disk; UEFI + GRUB beside a stand-in Windows) and checks the first boot: home folder, services, logs, the eth0 rule,
  the Windows partitions unchanged and listed by GRUB. Run on dkde-devel-20261128-1213 it fails on that ISO's known
  bugs (BIOS with its own installer; dual only with `INSTALLER=` 0.0.9-rc.1, its own cannot use free space). **Not yet
  seen to pass in full**: that needs a new ISO.
- [ ] Login text: commands and headings are coloured (agetty `\e{...}`; rendered with agetty, not booted). The
  uncle saw it "all on one line": the image files and agetty keep the lines, where he saw it is not known.

- [ ] **Boot menu `-toram` entry** (asked 2026-11-27): dkbuild's image writes it, live-initramfs r6 does the copy.
  The copy code was run with the repo's BusyBox in a sandbox (copy, too little memory, failed copy); **not booted**.
  To boot test: the system comes up, the disc can be removed, the installer still finds the image. With toram the
  installer no longer knows which disk the live medium came from, so it does not protect it.
- [ ] **The live init booted other ISOs** (found 2026-11-27 from the uncle's report that his ext2 drive was mounted):
  after 3 s without a volume of its label it took the first `.iso` with `live/rootfs.sfs` on any partition, label
  unchecked, and kept that partition mounted. Reproduced with fake drives: a CLI stick that appears after 6 s boots an
  old desktop ISO. That would explain his new kernel with dkrescue modules and /boot, empty lsmod, no x86_64 grub, a
  CLI boot reaching a desktop and the busy ext2 drive (**not confirmed on his machine**: ask for `findmnt
  /run/live/medium`, `losetup -a`, `findmnt | grep /run/live/host`). Fixed (live-initramfs r6 + dkbuild: build ID,
  label check, 15 s wait). Boot test: real stick, a data disk holding an older ISO. Every ISO made before this has it.
  This probably also changes what "open" below still is.
- [ ] **`grep: write error: Broken pipe`** (the uncle, 2026-11-27): dinit ignores SIGPIPE and did not reset it before
  exec, so every service and every shell below one had it ignored. Reproduced with the repository's dinit-0.23.0-r1.
  Fixed in dinit r2 (`reset-sigpipe.patch`; applies strictly, **not compiled**). In the booted image check, in a login
  shell and in a desktop terminal: `grep SigIgn /proc/$$/status` has bit 0x1000 clear, and `seq 100000 | grep . |
  head -n1` is quiet. On an old image: `exec env --default-signal=PIPE bash` (a shell cannot reset it with trap).
- [ ] **Dated ISOs** (2026-11-27): make every ISO that is handed out with `dkbuild image --date`, hand out the copy in
  `out/archive/`, and run `tests/iso-check.sh` on that file. In the booted image `cat /etc/fenriros-image` names the
  same build; ask for it in every problem report. Needs a rebuilt zig-out/bin/dkbuild.
- [ ] Open, not fixed by a rebuild: **Ctrl+Alt+F1..F12 in the Wayland desktop** (dkde-compositor keeps no wlr_session
  and handles no VT keys; a prompt was given for the dkde session: needs a new dkde and its recipe here); **the
  uncle's CLI image "boots to the desktop"** and the flashing console (he added `video=`; waiting for its value and
  `/proc/cmdline`, `/etc/issue`, greetd state, `~/.profile`, the ISO's sha256).

## `wallet-engine`'s cached dependency list: nothing to do

An earlier note asked for `cache/cargodeps/45d22ed4...da2.list` to be deleted by hand: it was uniffi-bindgen-cpp's
list under the name wallet-engine uses (BC-06; the two share a source). On 2026-11-27 the file was already gone (when
and why is not recorded). Only its `.config.toml` was left, which the next fetch overwrites: without the list,
wallet-engine's dependencies are fetched afresh. Not tried.

# Earlier: Handoff (2026-11-25, build tree on the new drive)

## Layout now

The source (git tree) is in /stuff/git/dkbuild. The build tree and repository are on the new 2 TB NVMe, ext4, mounted
at **/mnt/dkbuild**. These are links in the source tree (.gitignore covers them):
`repo/x86_64`, `logs/x86_64`, `cache`, `work`, `rootfs`, `out` -> `/mnt/dkbuild/...`.

- Checked after the move: all 4595 files in cache/sources match their SHA-256 names; repo and logs matched the old
  copies by checksum; `zig build test`, `check`, `outdated` (nothing), `pkg sdbus-cpp libdbusmenu`, and an image of
  dkde-devel (1.5 minutes, run from the source tree) all worked. The other cache/ stores were copied by rsync without
  a second checksum pass.
- Not copied: the 86 old subdirectories of work/ (build roots and scratch checkouts), and one unreadable setuid helper
  in the old rootfs/dkrescue (image builds recreate it). The old directories are still on /stuff as `cache.old`,
  `work.old`, `rootfs.old` and `out.old` (ignored through .git/info/exclude). **Not deleted:** they can go when the
  user says so.
- /mnt/scratch: dkbuild's own folders (dkbuild/, dkbuild-work/) were removed after those checks. The other data there
  was left alone. iso-archive keeps the 20 November ISO and the good one (the broken 18:56 one was deleted); the
  directory is read-only (`chmod u+w` to change it).
- /etc/fstab still has `default,nofail 0 0` for /mnt/dkbuild; `defaults,noatime,nofail 0 2` was advised (needs root).
- The new 4 TB drive is not set up. Suggested use: backups (ISOs, a copy of repo/ and cache/sources, the signing key).
  Signing key backups, made 2026-11-25 (unencrypted; directory 0700, file 0600): `/mnt/dkbuild/dkbuild-key-backup/`
  and `/mnt/scratch/dkbuild-key-backup/`. Not on the 4 TB drive yet (root owns its file system) and deliberately not
  on /stuff (Samba shares it read-write, as the build user). All copies are in one machine: an encrypted copy on a
  drive kept offline is still wanted. A key kept elsewhere can be
  given with `--key FILE` (`discs` got it on 11-25; docs/setup-ubuntu.md, 8).

## /stuff

**/stuff (btrfs) lost its last writes in the 11-24 reboot** (files went back to about 18:36-18:55; GitHub had the
commits). Processes had been stuck waiting for commits, and the kernel logs "BTRFS error: incorrect extent count"
(11-20 and 11-24). Not diagnosed. Do not trust it with the only copy of anything; no `btrfs check --repair`.

## ISO

**Good ISO:** /mnt/dkbuild/iso/dkde-devel-20261124-2134.iso (also in /mnt/scratch/iso-archive), SHA-256
6ac1e86caa39f3e7ee98a2517bf37bd68d58ee04f77b12ff86008872d603cdf7. Fixed in elogind r7, polkit r7, dbus r7,
dinit-services r8. Tested in QEMU (BIOS, the disc's boot loader, standard VGA and virtio): desktop, login screen,
sign-in (X11 session), polkit answers. **2026-11-25: the user reports it booting on real hardware** (the machine and
what was tried on it are not recorded). Its live/rootfs.sfs unpacks completely with unsquashfs 4.7.5 (a "no valid
squashfs superblock" report: unsquashfs given the whole .iso prints exactly that). **Not tested:** VirtualBox, installing to a disk, GRUB (r6 has
no recorded boot test). The login screen preselects "dkde (X11, dkde-wm)" (dkde's choice; not changed).
out/dkde-devel/dkde-devel.iso is whatever the last image build made.

## Standing orders (also in Claude's memory, project-standing-orders-2026-11-19)

- **World is stopped at the user's request; this overrides the next point until they ask for builds again.**
- When world is wanted: keep running `world --keep-going`, fix failures as they come, restart it if it ends or
  crashes while packages remain. A package that cannot be built goes in docs/unbuildable.md, after real fixes were
  tried.
- No QEMU boots (the user allowed it for testing the 11-24 ISO); do not push, release or publish without being asked;
  do not touch other repositories, sessions or processes.
- Upstream sources and build scripts are edited only with `sed` or a `.patch`, each explained in the recipe.
  Features are switched off only with a reason (recipe and docs/disabled-features.md).
- Daily-driver apps still pending: brave, code-oss, kdenlive (and electron, which several apps need).

## World

**The user is busy fixing bugs in other projects (util-core among them) and will come back to building after that.**

**Stopped on 2026-11-25 (about 19:00) at the user's request, during pass 7 (it was building firefox). Do not start it
again until the user asks.** The repo was pruned afterwards (no stale packages; 27 packages that no recipe provides
were left in place: mostly the removed Xfce and old libopenraw and libgtop files, but also `rustc-dev`, `zfs-kmod` and
`postgresql-client-libs`, which should be understood before anyone deletes them; brave lists rustc-dev as a build
dependency).

How to start it, when asked:

    systemd-run --user --unit=dkworld --collect -p OOMPolicy=continue --working-directory="$PWD" \
        --setenv=PATH="$PATH" "$PWD/contrib/worldloop.sh"

Stop it with `systemctl --user stop dkworld`. It runs outside the terminal on purpose: on 2026-11-25 at 10:31 the OOM
killer took a 20 GB rustc (30 GB of RAM) and systemd stopped the whole terminal tab: world pass 6 and the Claude
session with it. The service still ends if the user logs out (lingering is off). firefox's gkrust needs the most
memory seen so far.

It continues after the highest pass number. Watch `work/worldloop.log` and the newest `work/world<n>.log`. Also watch
for silent hangs (load under 1 and a quiet log): one `pnpm install` once hung for 7 hours. Build roots are in work/
(DKBUILD_FAST_WORK is empty unless set). docs/recipe-brief.md is the brief for recipe-writing helper agents.

Distinct failures: pass 4, 182; pass 6, 60 (not finished: OOM); pass 7, 28 (stopped). Most recipe fixes committed on
11-25 have **not been built**: pass 7 read the recipes when it started.

## Image builds

`./zig-out/bin/dkbuild image --verbose images/dkde-devel.toml`

## Security updates of 2026-11-25 (recipes only: NOT built)

openssl 3.6.5, python 3.14.10, nginx 1.30.8, linux and linux-headers 7.3.6, firefox and thunderbird 161.0 (they need
nss >= 3.133: nss 3.134 and nspr 4.41), httpd 2.4.71, webkitgtk 2.54.3, gnutls 3.8.14, dbus 1.16.4, git 2.56.1,
exim 4.100.2, haproxy 3.4.8. Sources fetched; every patch of these recipes applies (firefox/thunderbird lfs64.patch
and gnutls no-mini-dtls-fragments.patch rebased onto changed context). Checksums matched published ones for openssl,
python, linux, git, firefox, thunderbird, httpd, webkitgtk, haproxy, nss and nspr; nginx and exim had good PGP
signatures (keys fetched from their own sites); gnutls and dbus were only downloaded over HTTPS. The D-Bus release
notes were not read (the site blocked the fetch).

- **openssl: decided 2026-11-25, now 3.5.9 (long-term, to 2030)**, not 3.6.5. Evidence: 3.6 added 23 libcrypto
  functions and removed none; a scan of the newest build of every package (261 link libcrypto/libssl) found only
  osslsigncode using one. In the build image only OpenSSL's own files do (and its loader_attic engine, which an
  openssl package laid over the image does not replace). Build roots take the recipe's exact version, so the lower
  number is safe there; **after building openssl, run `dkbuild prune` before making an image**, since apk would
  prefer the older-built, higher-numbered 3.6.1 still in repo/. A 24 Nov advisory (Low) names 3.5.10, which had no
  download tag on 11-25: update to it when it is out (the check is held to 3.5).
- **Toward OpenSSL 4:** the same scan against 4.1.0 (257 libcrypto and 19 libssl functions removed, mostly the
  ENGINE API) found 31 of the 261 packages using one in their current builds, among them curl, nginx, httpd, python,
  nodejs, postgresql libs, openvpn, wpa-supplicant, tor, cmake, python-cryptography, ruby. That is not a count of
  what would break (many projects leave ENGINE out when built against 4), and it misses source changes (ASN1_STRING
  opaque, const changes). Suggested route: aim for the next 4.x long-term release (April 2027 by upstream's
  schedule), after test-building those 31 against 4.x.
- linux-lts 6.18.65 was added to the batch (checksum matched kernel.org's); zfs and virtualbox modules follow it.
- `dkbuild upstream` no longer reports pre-releases without `prerelease = true` in upstream.toml. **The user chose
  to keep all current ones** (2026-11-25): libcaca, libmspack, simde, winlab (opted in there) and the 46 recipes on
  git snapshots (they stay on their commits; the check reports releases newer than them).

## Open

- **Failing packages:** the table under "Under investigation" in docs/unbuildable.md has the state of each (ghc,
  dotnet, euro-office-documentserver, electron, brave, dj64dev, emacs, fceux, lomiri-url-dispatcher, mattermost,
  pdfcraft). audacity, abiword (new package wv), aisleriot (guile r5), dia and others have fixes committed and untried.
- **Source discs (fixed 2026-11-25, src/discs.zig):** they now carry every dependency store; creating them no longer
  fails on harmless file names (the private-key check now compares contents with the signing key, plus the name
  signing.rsa), on apostrophes, or on cache/ and repo/ being links (that also affected repository discs). Tested on a
  tiny throwaway tree (source and repo disc, import.sh, key guard). **Not tested:** the real tree (about 1.75
  million store files, 58 GiB, plus 64 GiB of sources): one xorriso -map line per file and a MANIFEST of some
  hundreds of MB on every disc may be too slow or large; and no offline rebuild from a disc has been tried.
  `dkbuild doctor` still does not check for python3, go, cargo, zig or patch.
- **Other problems the docs audit found (nothing changed in code):**
  - src/image.zig writes the commented repository line `#@cdrom /mnt/cdrom/apks/<arch>/Packages.adb`, but
    src/discs.zig puts a disc's index under `/data/apks/<arch>/` (a unit test expects the image.zig form too).
  - packages/s/systemd-boot's gen-systemd-boot writes `root=UUID=`, which needs an initramfs; without one it boots
    only if `SD_BOOT_CMDLINE` gives `root=PARTUUID=` (docs/install.md says how). Not boot-tested.
  - dkinstaller 0.0.6 (read, not tested) leaves greetd's `initial_session`, the `nullok` PAM copy and the live
    /etc/issue in an installed system. With another user name the live user is deleted, so the leftover session names
    no account (what greetd then does is untested); if the chosen name is the live user's, it would probably be
    logged in without a password. Note for that project: /stuff/git/dkinstaller/docs/live-greetd-leftovers.md.
- **onnxruntime:** its GitHub repository answered 404 (blocks calibre speech, fastembed, rapidocr, mineru). Recheck.
- **NTFS drive not shown in dkde-file:** packaging looked complete from the build logs; not tested on a running
  system (see docs/requests.md). The dkde side is being looked at separately.
- **pc:libpng:** the user asked whether "apk add can't resolve pc:libpng although libpng is in the repo" was fixed.
  No record of it was found; where it happened is not known; not investigated further.
- **Never built:** zig-ide, 0ad, cmark-gfm, wv, howard-hinnant-date, and cmark r2.
- **ISO:** the user will test it in VirtualBox; GRUB on BIOS has never been tested (an offer to test it in QEMU was
  not answered).
- **Old directories:** work.old, rootfs.old and out.old were deleted on 2026-11-25; `cache.old` on /stuff is kept
  as a second copy of the downloaded sources until there is a real backup.
- Local commits are not pushed (`git log origin/new-build-machine..HEAD`).

---

# Handoff (2026-11-12, before a reboot; updated after the agents finished)

The project roadmap is docs/roadmap.md (rewritten 2026-11-13 to match reality).

Read this first in the next session. It says where everything stands.

## Before/after the reboot

1. `sudo systemctl mask tmp.mount`, then reboot: /tmp becomes a normal directory
   on the root disk instead of a RAM disk (it took up to 15 GB of RAM and
   pushed swap to 7.1/8 GB). After the reboot `findmnt /tmp` should print
   nothing (or the root filesystem). The root NVMe is 89% full (104 GB free):
   keep an eye on it.
2. `~/.bashrc` now sets `CLAUDE_CODE_TMPDIR=/stuff/tmp/claude`, so Claude Code's
   scratchpad and agent downloads go to /stuff (1.1 TB free). A new Claude Code
   session picks it up; the old scratchpad (in /tmp) is gone after the reboot.
   The Chimera cports checkout used for porting was there: re-clone it with
   `git clone --depth 1 https://github.com/chimera-linux/cports <scratchpad>/cports-full`.

## World

Run 3 was started 2026-11-13 16:14 (`--color=never`, log work/world3.log) and was
still running at 20:24; run 4 has not been started. Older note: Claude Code killed
an earlier pass (low memory) at 261 packages built, while on openocd, openrc-settingsd, openshot. All 16 failures of that
pass have fixes committed but untested (list in git log since 88b01af).
`zig-out` is current (Gradle fixes) and `zig build test` passes;
`outdated --bump` was clean. Restart only when the user asks:

    DKBUILD_FAST_WORK=$HOME/.cache/dkbuild-work ./zig-out/bin/dkbuild world -P 3 --no-check --keep-going --color=always > work/world.log 2>&1; echo "world exit=$?" >> work/world.log

## Written today, not built

- htop 3.5.3, btop 1.4.8, bottom 0.15.0 (1f8cc10)
- gnome-online-accounts 3.58.1 + librest 0.10.2; GOA is an optional dependency
  of dkde: add `gnome-online-accounts-devel` to dkde's builddeps with the dkde
  release that uses it (7e648ac)
- chromium 157 (fetched, not built), electron 42 snapshot, typescript-go,
  rustc-dev, rust-wasm, xdg-utils, ast-grep (earlier today)

## Done after the handoff was first written (all committed, nothing pushed)

- **Recipes from four helper agents** (check + fetch pass, NOT built):
  dcb76ec (mail clients, desktop: 24 recipes), 89444ef (mail servers: 22),
  3b8404b (PHP/Perl web apps: 15), 30c5317 (Docker, Zabbix, Pi-hole, ...: 31).
  Blocked and not written: FileZilla, Netdata, Paperless-ngx, Mayan EDMS,
  Taiga, ERPNext, OpenProject, Twenty, Joplin; not planned: Frappe Books and
  Maybe Finance (archived). Reasons and 16 new questions for the user (4-19)
  are in docs/requests.md.
- **`dkbuild image --verbose`** (9f88da6): lists the packages and shows apk's
  Installing lines live.
- **Unmet so: dependencies** (cf18155), found by `image rescue` failing on
  libpulse-libs -> so:libpulsecommon-17.0.so. Scanner fixes (sibling private
  libraries, /usr/lib libraries without a soname) and release bumps that need
  building: libpulse r2, libproxy r2, tcl r2, tk r2, perl r10 (provides
  so:libperl.so), links r2, bsd-games r3, pipewire r10 (libjack in /usr/lib).
  Only pipewire's files change, so only what builds against pipewire rebuilds.
  The rescue image needs at least libpulse built:
      ./zig-out/bin/dkbuild pkg libpulse libproxy tcl tk perl links bsd-games pipewire
  (or the next world run). Still unmet: metasploit (prebuilt payloads),
  so:libc.musl-x86_64.so.1 (claude-code, bootstraps) - questions 18, 19.
- **`dkbuild prune`** ran: 1222 old packages removed (15 GB -> 11 GB, 3892 left).
- **`dkbuild upstream`** (967e7b3): reports newer upstream releases; overrides
  in upstream.toml; first run: 775 updates of 2100, 145 not checkable
  (`dkbuild upstream --all`). Daily notification: user units in
  contrib/systemd/ (not installed; the user enables them).

## Follow-ups after the user's answers (all committed)

- php 8.4.27 + php8.5 (663894e), FileZilla + libfilezilla + fzssh (fc7951e),
  commercial add-ons reviewed (c55f9ec, 8a5ef06: Stalwart enterprise and
  Stirling proprietary out - their licences forbid redistribution; Zabbix Java
  gateway built from source), ruby4.0 + OpenProject (see git log). New
  questions 20-23 in docs/requests.md. User policies: memory
  feedback-app-policies.

## 2026-11-13: everything requested is written (nothing built)

Brave, Euro-Office + Libera Suite, Proxmox VE, GHC/ShellCheck, the Haskell
programs on the new hackagedeps store, bashrs, brush, xmessage: all
committed (git log). zig-out has every dkbuild change (hackagedeps,
upstream, image --verbose, scan fixes, unique snapshot temp files);
`zig build test` passes; the whole tree checks (2254 recipes).
Questions 24-38 in docs/requests.md. pve-qemu's snapshot sha256: see git log
(filled in after its fetch).

## Android NDK from source (Claude's own task)

Plan and survey: wip/android-ndk/NOTES.md. Next steps:
1. `src/snapshot-android-ndk.sh` (+ entry in src/fetch.zig snapshot_scripts):
   sparse blob-less shallow clones of the repositories in NOTES.md at
   android-17.0.0_r1 plus platform/ndk at ndk-r30 and build/soong
   (cc/ndkstubgen, cc/symbolfile), widened to the module paths, packed
   reproducibly.
2. A generator (Python, in the recipe's files/) that reads the `ndk_headers` /
   `ndk_library` modules and installs headers, runs ndkstubgen per arch/API
   (21..37), compiles stubs and crt objects.
3. Recipes: android-ndk-sysroot, android-ndk-runtimes (compiler-rt, libunwind,
   libc++ per Android arch from the tree's LLVM), android-ndk (layout,
   wrappers, ndk-build, cmake toolchain, glslc link to shaderc).
4. Phase 2: static bionic (libc.a), simpleperf, lldb-server.
Survey checkouts: work/ndk/aosp.

## Still open (unchanged)

- Questions in docs/requests.md: Kerberos for curl (Heimdal vs MIT), ast-grep keep/drop.
- Brave (wip/brave/NOTES.md), Euro-Office, Proxmox VE after Chromium.
- Unwritten special cases: PDFium, Frida, Anki, OpenKiosk, Bitwarden desktop,
  Issie, RustDesk client (Flutter is glibc-only), KeePass 2 and gbrainy (Mono),
  epson escpr2 (source RPM), MatterControl (Windows-only).
- The old dotnet snapshot (10.0.114 seed) in cache/snapshots can be deleted.
- Nothing pushed.

## 2026-11-13, after the user's answers (requests.md "Answers")

Done and committed: noscan + musl-alpine-compat + metasploit r2, stalwart r2
(no SEL code), syncthing r2, git-annex r2, pydeps + python-lock, yarn-lock
(yarn 2+ via the npm store; tested on Joplin's lock).
Four helper agents stopped part-way (login error); the user said to skip
them for now. Their unfinished work is in `git stash list` ("unfinished
agent work 2026-11-13"): Brave keys/Leo licence, Euro-Office unbundling +
fonts, legacy OVMF, ifupdown2/FRR/libyang/rtrlib + pvenetcommit, PBS client,
erlang/elixir/rabbitmq-server, grpc + Zabbix APM. None of it checked yet.
Next with the new stores: Paperless-ngx, Mayan EDMS, Taiga, ERPNext (pydeps),
Twenty, Joplin (yarn-lock).

## 2026-11-13: world runs 1-3, fixes, new packages (nothing pushed; master = new-build-machine)

**World runs.** Run 1: 45 failed / 660 skipped. Run 2: 28 failed (libcamera blocked
654 skipped). Run 3 (started 16:14, `--color=never`; later runs use
`--color=always`, read with `less -R`) was still going: its 596-package skip was one
failure, libvisual-plugins (po/Makefile top_builddir; gst-plugins-base needs it), fixed
in r3. Run 4 has NOT been started: the user starts it. Every fix below is untested until
run 4. A hung compile (dovecot's test-json-generator.c, clang -O2) was killed by hand;
dovecot r2 builds that file at -O0 first (not confirmed to avoid the hang).

**Fixed (committed, untested):** libcamera r3 (install loop exit status), btop, kronosnet,
libfilezilla r4, libobjc2, opensp, libmodbus, indi, imhex, open-isns, mariadb r3 (PCDIR),
gcc r2, ruby4.0, perl-authen-pam/xml-sax, opensmtpd, libmemcached-awesome r3, vectorscan,
thin-provisioning-tools, tini, ghc r4 (hsc2hs response file `--target=`), python-jpype1,
libpathrs, stalwart r3, the Gradle ones (dkbuild sets -Dorg.gradle.native=false; ghidra
flat repo patch, geogebra pin, logisim checkstyle, coulomb, zaproxy add-ons, stirling),
dart, dotnet r5 (stub liblttng-ust-tracepoint for the seed SDK), euro-office-v8,
euro-office-core r2 (third-party sources), gdevelop r4, jogamp r4, listmonk, vikunja,
uptime-kuma, scratch-desktop, pi-hole, kismet r4, libofx r3 (libxml++2 new, auto_ptr shim),
moby, rspamd (!lto, unconfirmed), exim, gnustep-base, the Proxmox Rust ones.

**New recipes:** base-devel (LLVM, zig, Rust, nasm, yasm, cmake, autotools, ...), yasm,
rust-bootstrap + `rust` built from source against llvm22 (selfhost; rust-wasm and
rustc-dev are now part of it; WASI targets need a wasi-libc package that does not exist),
24 FFmpeg libraries (opencore-amr, vo-amrwbenc, libilbc, codec2, kvazaar, libvmaf,
libaribcaption, libaribb24, zeromq, libvpl, libudfread, mujs, flite, shine, quirc,
rabbitmq-c, vvenc, xavs2, davs2, uavs3d, svt-jpeg-xs, oapv, libdc1394, libraw1394,
libiec61883, libavc1394), whisper.cpp (private ggml under /usr/lib/whisper.cpp), ffmpeg r8
and mpv r5 with everything on (left off: chromaprint and opencv, which depend on ffmpeg;
OSS; celt), sox-ng r3 (ffmpeg, AMR), dkman 0.5.0 (-Dinstall-as-man), dkconsole 0.2.0,
dkde 0.2.0, greetd 0.10.3, and dkde's optional dependencies (brightnessctl, qt6ct, kvantum,
swaylock, tmux, webp-pixbuf-loader, papirus-icon-theme, gnome-online-accounts-gtk,
f2fs-tools, jfsutils, reiserfsprogs, nilfs-utils, udftools, fatresize). Not packaged:
qt5ct (no Qt5), hfsprogs (no portable source), waylock, gtklock.
desktop-dkde r4 pulls them all in (policy: optional deps are runtime deps). gvfs r2 has
the GOA/OneDrive/Google backends on; dkde depends on gvfs, gnome-online-accounts and
NetworkManager.

**Image tool (src/image.zig, SPEC section 8):** `issue` (writes /etc/issue), `console`
("agetty"|"dkconsole": tty1-5 on dkconsole, tty6 and serial stay agetty; the autologin VT
stays agetty), `login` ("console"|"greetd": greetd initial_session for autologin; nullok
PAM file only when a user has an empty password), `seat` ("seatd"|"elogind": with greetd, "elogind"
makes greetd wait for elogind and adds pam_elogind to its PAM file; the image lists the elogind package and
service itself; used by dkde-devel so Shut Down needs no password), `unwanted` (apk `!name`). images/dkde.toml
boots through greetd on VT 7 with NetworkManager, no base-net, unwanted dhcpcd.

**Open / watch:** the Rust source build and the FFmpeg libraries are the biggest untested
chains; xavs2/davs2/libdc1394 may not build; VT 7 for greetd and dkde-session as an
initial_session are unconfirmed; `dkbuild upstream` for brush now follows brush-shell tags.
Uncommitted on purpose: images/rescue.toml.save (the user's editor backup).

## Recipe script gotchas (2026-11-22)

- The recipe macro expander turns every `%%` into one `%`, wherever it stands (src/macro.zig): shell's longest-suffix removal
  `${x%%pat}` reaches the build script as the shortest one, `${x%pat}`. The two agree only when the pattern can match once
  (`${b%%:*}` on `name:js`); with a pattern that can match twice they differ (betterbird's series lines `## patch  ## comment`
  came out as `## patch  #`). Use `sed` or `cut` in recipes, or `${x%${x#?}}`-style tricks that need no `%%`. `${x##pat}`
  is not affected.
- Scripts run under dash: no `${x/a/b}`, no `[[ ]]`, no arrays; quotes inside a variable that is expanded unquoted
  (`MUOPTS='LD="a b"'`) are literal characters.
