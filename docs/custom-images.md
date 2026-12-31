# Custom images: your own FenrirOS spin

`dkbuild image` makes a live ISO, a root tarball or a squashfs from an image file (SPEC.md 8). The packages
don't have to be built by you: an image can take them from the FenrirOS repository, or any other one, and add
yours. Your settings, files and commands go into the image file, and you can change the root by hand before it
is packed.

The offline build is not given up for this. Making the image never uses the network. Downloading is a separate
step, as `dkbuild fetch` is for sources: `dkbuild image --fetch` puts everything the image needs into
`cache/images/<arch>/`, and from then on the image is made with the network cable out, as often as you like.

## The short version

```sh
dkbuild image --fetch images/myspin.toml    # with the network: download what it needs
dkbuild image images/myspin.toml            # with no network: make it (out/myspin/)
dkbuild image --chroot images/myspin.toml   # the same, with a shell in the root before it is packed
dkbuild image --test images/myspin.toml     # the same, tested by dktest before it is packed
```

```toml
# images/myspin.toml
name     = "myspin"
packages = ["base", "base-net", "linux", "live-initramfs", "dklilo", "desktop-dkde", "my-tool"]
output   = ["iso"]

# Where the packages come from, in order of preference: "local" is this tree's repo/<arch>/ (what you
# built: my-tool), then the FenrirOS repository for everything else.
sources  = ["local", "https://repo.fenriros.dev/x86_64/Packages.adb"]

# Files copied over the root: images/myspin/etc/..., images/myspin/usr/share/backgrounds/...
overlay  = "myspin"

# Commands run inside the finished root, as a system.
customize = """
echo 'myspin' > /etc/hostname
"""
```

## Where the packages come from: `sources`

`sources` lists repositories in order of preference. When two of them have a package of the same name, apk takes
the newer version. At the same version it takes the first source, so your own build of a package wins over the
FenrirOS one.

- `"local"`: this tree's `repo/<arch>/`, what `dkbuild pkg` built. This is the default (`sources = ["local"]`),
  and an image file without `sources` is made exactly as before.
- A URL: `https://.../<arch>/Packages.adb`, as in `/etc/apk/repositories`.

A spin with no packages of its own lists only the URL. It then needs no `repo/` at all: a FenrirOS system with
`dkbuild` installed, the tool root (`rootfs/image-tools`) and the repository's key are enough.

**Signing keys.** apk checks every index and package against the keys in the tree's `keys/`. Put the public key
of each repository you use there: FenrirOS's `dkbuild-signing.rsa.pub` for the official one, a friend's for
theirs, and your own, made by `dkbuild` when you first build a package. The image ships the same keys in
`/etc/apk/keys`, so the installed system can update from those repositories. `repositories` (what the image's
`/etc/apk/repositories` says) and `target_repositories` (what the installer writes) are separate keys:
`sources` only says where the image is made from.

## Offline: `--fetch`, then build

`dkbuild image --fetch FILE` is the one step that uses the network. In the sandbox, with the network on, apk
resolves the image's whole package list against every source, exactly as the real build will. That includes
`unwanted` and, with `docs = true`, the documentation packages. It installs them into a scratch root, which is
thrown away, keeping every package it downloads and the repositories' indexes in `cache/images/<arch>/`. Package
scripts are not run.

`dkbuild image FILE` then installs with `--no-network` from this tree's repository and that cache. If the image
file has changed since the last fetch, or the cache lacks a package, apk stops ("masked in: --no-network") and
dkbuild says to fetch again. Nothing is downloaded behind your back.

When to fetch again: after adding packages to the image file, and whenever you want newer packages from the other
repositories. The cache keeps the versions it fetched, so the same image file and the same cache give the same
image. The cache is shared by all images of an architecture, and an old file in it costs only space.

`cache/images/` can be copied to another machine, a USB stick or a repository disc, like the source cache.

## Your settings: what an image file can say

Everything SPEC.md 8 lists still applies: `packages`, `exclude`, `unwanted`, `services`, `[[users]]`, `hostname`,
`autologin`, `session`, `login`, `seat`, `issue`, `welcome`, `console`, `docs`, `repositories`,
`target_repositories`, `target_issue`, `output`. The keys for spins:

| Key | Does |
|---|---|
| `sources` | the repositories the packages come from (above) |
| `overlay = "dir"` | a directory, relative to the image file's, copied over the root after the packages and the image's own settings (so it can replace `/etc/issue` or greetd's config). Its files become root's: change an owner with `customize` (`chown -R user: /home/user`) |
| `customize = """..."""` | shell commands (`sh -e`: the first failure stops the image) run inside the root after the overlay |

In order, an image is made as follows:

1. **packages**: from `sources`, with no network.
2. **settings**: host name, repositories, services, users, consoles, login, issue, welcome.
3. **overlay**: your files over the root.
4. **customize**: your commands, run in the root.
5. **`--chroot`**: your shell, if asked for.
6. **outputs**: rootfs, tar, squashfs, iso.

`customize` and `--chroot` run in the root as a system. It is the root of the command, with its own `/proc`, the
sandbox's `/dev`, and empty `/tmp` and `/run`. Those are mounted over the root and never end up in the image. The
commands are the image's own (its `/bin/sh`, its tools), as root, with no network. Use them for what a package
would do at install time on a real machine: enable a dksysconf task, generate locales, set a default
application, compile schemas. The image needs a shell (dash or bash in `packages`), and dkbuild checks that it
has one.

## By hand: `--chroot`

`dkbuild image --chroot FILE` stops after `customize` and gives you a shell in the root, as root, on your
terminal. Install nothing from the network there: apk has no network in the sandbox. Edit files, try commands,
remove what you don't want, then:

- `exit` (or Ctrl-D): the image is made from the root as you left it. dkbuild lists the files that changed in
  the shell, on screen and in `out/<name>/chroot-changes.txt`. Removed files are not listed.
- `touch /ABORT-IMAGE`, then `exit`: nothing is made, and `out/<name>/` keeps the last good image.

Ctrl-C in the shell stops the command you ran there, not dkbuild.

What you do by hand is not in the image file, so the next build won't repeat it. `--chroot` is for finding out
what a spin needs. Once you know, put the files into the overlay (`chroot-changes.txt` says which) and the
commands into `customize`, so the image file describes the whole spin.

## Tested before it is packed: `--test`

`dkbuild image --test FILE` runs dktest (docs/dktest.md) over the finished root, after `customize` and `--chroot`
and before the outputs. dktest is installed, with the image's own apk and from the same repositories with no
network, into an overlay over the root that is thrown away afterwards: the image does not get dktest. Every
installed package is tested: its programs and libraries find what they need, its scripts' interpreters are there,
its Perl and Python modules load, and its own tests pass. A failure stops the image (`out/<name>/` keeps the last
good one); the results are kept as `out/<name>/dktest.json`. `--fetch` downloads dktest with the rest, so this works
offline too. The image needs apk-tools and a shell (dash or bash).

A full desktop image takes some minutes. Release images should always be made with `--test`.

Before an image, `dkbuild check --repo` says whether anything in `repo/` was built against a library that is gone (a
soname that moved on): such a package cannot be installed, and the image would stop at apk's "unable to select
packages". It prints the `dkbuild enqueue` line that rebuilds them.

## Your own packages

A spin that needs a program FenrirOS doesn't package gets a recipe, as in this tree (`docs/recipe-brief.md`).
`dkbuild pkg my-tool` builds it into `repo/<arch>/`, and the image takes it from there with `"local"` first in
`sources`.

**Not done yet:** a package build takes its build dependencies only from the tree's own `repo/`, not from
`sources`. A program that needs only the base image (the compiler, make, the C library) builds as it is. One that
builds against libraries means building those too, or copying their `.apk` files from the FenrirOS repository
into `repo/<arch>/` and re-indexing. Taking build dependencies from a fetched repository, with the same
fetch-then-offline step, is the next part of this work.

## How this compares

Debian's live-build has package lists, `includes.chroot/` (an overlay) and `hooks/` (commands in the chroot).
Arch's archiso has `packages.x86_64`, `airootfs/` (an overlay) and a customize script, and both download while
they build. Here the image file holds all of it, and downloading is the separate step, so the image itself is
made offline and can be made again the same way.
