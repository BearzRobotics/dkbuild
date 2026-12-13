# Setting up dkbuild on Ubuntu

This takes a bare Ubuntu machine (24.04 is the one this was tested against) to a signed apk repository you built
yourself. Nothing here needs root except installing packages and one kernel setting. FenrirOS is not yet a build host,
so Ubuntu is the first one.

What you will have at the end: `repo/x86_64/` with `.apk` files and a signed `Packages.adb` index, built from the
recipes in `packages/` inside a sandbox on top of the DKRescue image.

## 1. What the machine needs

| | |
|---|---|
| Disk | at least 20 GB free where the project lives, which is what `doctor` checks (the unpacked image is 4.2 GB, plus sources, build trees, packages). The whole tree needs far more: on the build machine on 2026-11-25, `cache/` was about 139 GB and `repo/` 24 GB, not counting build trees |
| RAM | 8 GB is enough for small sets of packages; use at least 16 GB for the whole tree (LLVM, Rust and other large builds; a 20 GB `rustc` was once killed on a 30 GB machine) |
| Kernel | Linux 5.11 or newer with user namespaces and overlayfs (every current Ubuntu has both) |
| CPU | x86_64 (the only architecture built so far) |

## 2. Host packages

```sh
sudo apt install ca-certificates curl git tar unzip xz-utils lzip xorriso squashfs-tools util-linux uidmap openssl golang-go
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh     # cargo, for recipes with Rust dependencies
```

| Package | Why |
|---|---|
| `curl`, `ca-certificates` | downloading sources: the only step that uses the network |
| `golang-go` (any version), `cargo` (rustup's is fine) | vendoring the Go modules and Rust crates of recipes with `godeps` or `cargodeps`, at fetch time; `GOTOOLCHAIN=auto` fetches whatever newer Go a module asks for |
| `tar`, `xz-utils`, `unzip` | source tarballs and `.zip` sources |
| `xorriso`, `squashfs-tools` | reading the DKRescue ISO and unpacking its root |
| `util-linux` | `unshare`, used by `doctor` and `bootstrap-root` to test namespaces |
| `uidmap` | `dkbuild image` with users (your ranges in `/etc/subuid` and `/etc/subgid`) |
| `openssl` | making the repository signing key |
| `git` | cloning this project |

## 3. Let Ubuntu run the sandbox

Every build runs in new user, mount, PID, network, UTS and IPC namespaces. **Ubuntu 23.10 and later block
unprivileged user namespaces with AppArmor**, so the sandbox cannot start until you allow them:

```sh
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
echo 'kernel.apparmor_restrict_unprivileged_userns = 0' | sudo tee /etc/sysctl.d/60-dkbuild.conf
```

The first line takes effect now, the second keeps it after a reboot. (Older Ubuntu does not have this setting; skip
it.) `dkbuild doctor` (step 6) tells you if this is the problem.

## 4. Zig 0.17.1

dkbuild is written in Zig and needs **0.17.1** (not on apt). Either:

```sh
zvm install 0.17.1 && zvm use 0.17.1       # if you use zvm
```

or download the Linux x86_64 tarball from <https://ziglang.org/download/>, unpack it, and put the `zig` binary on
your `PATH`. Check with `zig version`.

## 5. Get the code

```sh
mkdir -p ~/de && cd ~/de
git clone https://github.com/BearzRobotics/dkbuild.git
cd dkbuild
zig build                                  # -> zig-out/bin/dkbuild
```

The repository is public. dkbuild's one library,
`toml-zig`, needs no clone of its own: `build.zig.zon` pins its v0.3.0 release by URL and hash, and the copy is
committed under `zig-pkg/`.

## 6. Check the machine

```sh
./zig-out/bin/dkbuild doctor
```

It checks the programs above, that user namespaces and an overlay file system work for you, free disk space, the
signing key and the build machine. For anything wrong it prints the fix (including the `apt install` line for missing
programs). **Run it until it ends with `ok: this machine can run dkbuild`.** "absent" for the signing key and the
build machine is normal at this point; the next two steps create them.

## 7. The build machine (the DKRescue image)

Builds run on the DKRescue system: its root filesystem is the read-only base that every build sits on. Copy the ISO
to the machine and unpack it (about a minute, 4.2 GB, no root needed):

```sh
./zig-out/bin/dkbuild bootstrap-root /path/to/dkrescue.iso
```

The image these instructions were tested with is 1,166,366,720 bytes with SHA-256
`b3929359a8c9d9c9dd29f928dd756564a763dbada5dc3a1128a8b5c0c504ea72`; check yours with `sha256sum`. The command also
accepts the ISO's `rootfs.sfs` or a root tarball. It unpacks into `rootfs/dkrescue/` and ends with
`ok: ./rootfs/dkrescue is a usable build machine`, after confirming the toolchain is there and that the root runs
its own `apk` and `clang` from inside a user namespace. `--force` replaces an existing unpack.

## 8. The signing key

Every package and the repository index are signed. The private key never goes in the repository.

**If you already have one** (for example from the machine this was developed on), copy it:

```sh
mkdir -p ~/.config/dkbuild && cp /path/to/signing.rsa ~/.config/dkbuild/ && chmod 600 ~/.config/dkbuild/signing.rsa
```

`keys/dkbuild-signing.rsa.pub` in the repository is the matching public key.

**If you do not**, make one, and replace the public key in `keys/` with its public half:

```sh
mkdir -p ~/.config/dkbuild && openssl genrsa -out ~/.config/dkbuild/signing.rsa 4096
chmod 600 ~/.config/dkbuild/signing.rsa
openssl rsa -in ~/.config/dkbuild/signing.rsa -pubout -out keys/dkbuild-signing.rsa.pub
```

Keep a copy of the private key somewhere safe, off the machine: **encrypted, on a drive kept offline** (for
example `gpg -c signing.rsa` on its own USB stick, not the one you boot or carry ISOs on). Never put it on a
package or source ISO, in git, or on a shared drive: anyone holding it can sign packages every FenrirOS system
trusts. Without it you cannot sign more packages for systems that already trust the old one, and every one of
them would have to be told to trust a new key. If the
private key and `keys/*.pub` do not match, the index step fails; that is the thing to check first.

### A key kept somewhere else: `--key`

`pkg`, `world`, `prune` and `discs` take `--key FILE` when the private key is not at the default path, for
example on a drive that is only plugged in when something is signed:

```sh
./zig-out/bin/dkbuild world --keep-going --key /media/usb/signing.rsa
./zig-out/bin/dkbuild discs --key /media/usb/signing.rsa --media usb images/source.toml
```

- Its public half must be in `keys/`.
- Give it the key file itself: a `gpg -c` backup has to be decrypted first. A key with a passphrase has not been
  tried.
- `discs` stops if the file given does not exist. Without `--key` and without a key at the default path, a source
  set is made **unsigned**; a repository set is refused. No disc may carry a copy of the key given or of the one
  at the default path: `discs` compares the contents of every file with both.
- `contrib/worldloop.sh` passes no `--key`: world passes started by it use the default path.

If the key lives only on a removable drive, that drive is its only copy until you make another: **keep a second
backup**, on a different drive.

## 9. Build the repository

```sh
./zig-out/bin/dkbuild check          # every recipe in packages/ is valid
./zig-out/bin/dkbuild pkg zstd       # a first, small build
./zig-out/bin/dkbuild world --keep-going   # every recipe that is out of date
ls repo/x86_64/                      # the packages and Packages.adb
```

What to expect: the first run downloads the sources (kept in `cache/`) and builds in dependency order. The tree has
about 3,200 recipes, so building all of it takes a very long time and a lot of disk, and not every recipe builds
(see `docs/handoff.md` and `docs/unbuildable.md`); `--keep-going` carries on past failures. Each package prints
`built <name>` and where its log is (`logs/x86_64/`). Run it again and it says `up to date` for everything,
because a package is rebuilt only when its recipe, patches, files, the architecture profile or something it
builds against changes. `dkbuild pkg <name>...` builds just those and what they need.

Things that look like errors and are not:

- `note: taken from the base image (no recipe provides them): ...` — dependencies the tree does not build; they
  are expected to be in the DKRescue image. (Stage 1 does not check this; stage 2 will.)
- `error: <name>: its recipe, patches or files changed but the release is still rN` — you edited a recipe without
  bumping its `release`. Bump it, or pass `--force`. After you change something every recipe depends on, such as
  `profiles/x86_64.toml`, use `dkbuild world --force` once.

## 10. Use the repository

The index is `repo/x86_64/Packages.adb`. On a system that uses apk (DKRescue, or a FenrirOS image later), trust the
key and add the repository:

```sh
cp keys/dkbuild-signing.rsa.pub /etc/apk/keys/
echo /path/to/dkbuild/repo/x86_64/Packages.adb >> /etc/apk/repositories     # a local path
# or serve repo/x86_64/ with any web server and use its URL:
echo http://host/x86_64/Packages.adb >> /etc/apk/repositories
apk update && apk add zstd
```

(A line whose URL ends in `.adb` is an index; see `apk-repositories(5)`.) `dkbuild image` installs these packages
with `apk add` into the images it makes (`images/*.toml`), and `tests/repo-install.sh` checks an `apk add` from the
repository. `docs/install.md` covers installing a system and using a repository disc.

## 11. The tests

```sh
./tests/run-all.sh
```

Unit tests, the recipe check, then end-to-end scripts that build small test packages in the real sandbox: no
network, no host files visible, nothing left behind; dependency chains; rebuild decisions; installing from the
repository; linking a program against the musl package; the Chimera importer; parallel builds. All should print `ok:`
(the forgotten-dependency one says `skipped`, by design). `tests/qemu-iso.sh` and `tests/qemu-pam.sh` boot a built
ISO in QEMU; `run-all.sh` does not run them.

## 12. Bringing in a Chimera recipe

Chimera's `cports` tree has recipes for most of the base system. `dkbuild import-cbuild` turns a template into a
draft recipe; it reads the Python as text and never runs it.

```sh
git clone --depth 1 --filter=blob:none --sparse https://github.com/chimera-linux/cports.git ~/cports
git -C ~/cports sparse-checkout set main/xz
./zig-out/bin/dkbuild import-cbuild --out imported ~/cports/main/xz
```

It writes `imported/xz/package.toml` (and copies `patches/` and `files/`) and prints a report:
`TODO` lines are things a person must finish (each is also left in the recipe as a `# TODO(cbuild): ...` comment),
`dropped` lines are template settings with no equivalent, `check` lines are things to look at. Copy the directory
to `packages/<letter>/`, fix the TODOs, run `dkbuild check`, then `dkbuild pkg <name>`. Dependency names are Chimera's
(`zlib-ng-compat-devel`, `openssl3-devel`) and may need changing. cports is BSD-2-Clause; the draft's header
keeps the attribution.

## 13. Where things are

| Path | What | In git? |
|---|---|---|
| `packages/<letter>/<name>/` | recipes: `package.toml`, `patches/`, `files/` | yes |
| `profiles/` | per-architecture settings | yes |
| `keys/` | public signing key(s) | yes |
| `docs/`, `SPEC.md` | design | yes |
| `rootfs/dkrescue/` | the unpacked build machine (4.2 GB) | no |
| `cache/` | downloaded sources, named by checksum, and the shared dependency stores (Go, Rust, Zig and others; SPEC.md 7.4) | no |
| `work/` | build trees; removed when each build ends | no |
| `logs/x86_64/` | one log per build | no |
| `repo/x86_64/` | **the repository you built** | no |
| `out/` | images and disc sets (`dkbuild image`, `dkbuild discs`) | no |
| `zig-pkg/` | the pinned copy of `toml-zig` | yes |

Optional: to keep the large directories on another disk, make `repo/x86_64`, `logs/x86_64`, `cache`, `work`,
`rootfs` and `out` symbolic links to directories there (the build machine uses a second disk mounted at
`/mnt/dkbuild`). `repo/` itself stays a directory. `.gitignore` covers the links.

To start over: delete the contents of `repo/x86_64/`, `work/` and `logs/` (and of `cache/` to download again). Unpack the image again with
`bootstrap-root --force` if `rootfs/dkrescue/` is damaged.

## 14. When something goes wrong

| Symptom | Likely cause and fix |
|---|---|
| `unshare` ... `Operation not permitted`, or `doctor` says BLOCKED | Ubuntu is blocking user namespaces: step 3 |
| `doctor`: overlay `FAILED` | kernel older than 5.11, or `sudo modprobe overlay` |
| `error: rootfs/dkrescue is missing` | step 7 |
| `no signing key` / `signing key ... not found` | step 8 |
| `apk mkndx failed` after a key change | `keys/*.pub` does not match `~/.config/dkbuild/signing.rsa` |
| `download of ... failed: ... 404` | the upstream moved the file; the recipe's URL (or checksum) needs updating |
| `No space left on device` | free more space (see section 1); also `df -h /tmp` (nothing here uses `/tmp` for big files, but other tools do) |

A failed build prints the end of its log; the whole log is in `logs/x86_64/<name>-<version>-r<release>.log`.
`dkbuild pkg --keep-root <name>` keeps the build tree under `work/<name>/` for a look.
`dkbuild pkg --reuse-root <name>` (one package) carries on in that kept tree instead of deleting it: the build root's
writable layer (dependencies already laid in), the unpacked and patched source and the objects already built stay, the
recipe's `patches/` and `files/` are copied again and `destdir` is emptied. The patch and `setup` steps are NOT run again (they
already ran there, and a setup that moves or links files fails the second time); `build`, `check` and `install` run. A change
to `setup` or the patches needs a clean build. For long builds (Brave, Chromium): ninja continues where it stopped. The tree is kept afterwards. With no kept tree the build starts clean. Not for `world`,
not with `--twice`, and not for a package that goes into a release: build that one clean.

## 15. What this does not do yet

- Only **stage 1**: builds run on the DKRescue image, so a dependency a recipe forgot to declare can still build
  (the image has it). Stage 2 will fill build roots from declared packages only and catch that.
- No cross-compiling; only x86_64.
- Recipes can be imported from Chimera (step 12); a Solus `package.yml` importer was dropped (recipes come from Chimera and Alpine).

The design, with the reasoning, is in `SPEC.md` and `docs/decisions/`.

## Moving a build to another machine

Everything the build needs that is not in git:

| What | Where it goes | Notes |
|---|---|---|
| The signing key | `~/.config/dkbuild/signing.rsa`, or anywhere with `--key FILE` (step 8) | Private; copy it over a safe channel. Its public half is `keys/dkbuild-signing.rsa.pub` (in git). |
| The DKRescue ISO | anywhere, e.g. `~/dkrescue.iso` | `dkbuild bootstrap-root ~/dkrescue.iso` unpacks it into `rootfs/dkrescue/`. The current build is the one that boots to a desktop on real hardware. |
| `zig` 0.17.1 | on the PATH | Builds dkbuild, and fetches Zig dependencies for recipes with the `zigdeps` option. |
| `go`, `cargo` | on the PATH | Vendor Go modules and Rust crates for recipes with `godeps` and `cargodeps` (fetch time only). |
| `cache/` (optional) | the project's `cache/` | Copy it over (or from a source ISO, when there is one) and nothing is downloaded again: every source tarball and vendored dependency is in it, named by checksum. |
| `lzip` and the other host tools | `apt install` | See section 2. `dkbuild doctor` lists most of what is missing (it does not check for `lzip`, `go` or `cargo`). |

Then:

```
git clone https://github.com/BearzRobotics/dkbuild.git && cd dkbuild
zig build
./zig-out/bin/dkbuild doctor
./zig-out/bin/dkbuild bootstrap-root ~/dkrescue.iso
./zig-out/bin/dkbuild world --no-check --keep-going -P 3
```

`--keep-going` builds everything that can build and prints which recipes failed and
which were skipped because something they need failed. The first pass takes hours
(LLVM, Zig and the kernel are the long ones); use at least 16 GB of RAM and keep `/tmp`
off a small RAM disk. Recipes that need a manual fix are listed in the failed set.
`-P 3` runs up to three builds at once, which keeps a 12-core machine busy through
the many small packages; LLVM and Zig still run alone. Leave it out on an 8 GB machine.
