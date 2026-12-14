# How FenrirOS is built: dkbuild

dkbuild is the tool that makes FenrirOS. It reads one recipe per package (TOML), builds each in an unprivileged sandbox with no network, and produces signed
apk packages, a repository, and the ISO images. It is written in Zig. You do not need it to use FenrirOS; you need it to change or rebuild the
distribution.

Source and full documentation: <https://github.com/BearzRobotics/dkbuild> (`README.md` to start, `SPEC.md` for every detail).

## A recipe

`packages/z/zstd/package.toml`, shortened:

```toml
name     = "zstd"
version  = "1.6.0"
release  = 2                      # raise it after any change to the recipe
summary  = "Fast lossless compression"
license  = "BSD-3-Clause OR GPL-2.0-only"
source = [
    { url = "https://github.com/facebook/zstd/releases/download/v1.6.0/zstd-1.6.0.tar.gz", sha256 = "..." },
]
builddeps = ["lz4-devel", "xz-devel"]
build = '''
%make
'''
install = '''
%make_install PREFIX=/usr
'''
```

Beside it may be `patches/`, `files/` (what the package ships or reads) and `scripts/` (apk install scripts).

## Building

On a Linux host (Ubuntu 24.04 is the reference) with Zig:

```sh
git clone https://github.com/BearzRobotics/dkbuild.git && cd dkbuild
zig build
./zig-out/bin/dkbuild doctor                         # checks the host and prints fixes
./zig-out/bin/dkbuild bootstrap-root dkrescue.iso    # unpack the build system
./zig-out/bin/dkbuild check zstd                     # validate a recipe
./zig-out/bin/dkbuild fetch zstd                     # download and verify its sources
./zig-out/bin/dkbuild pkg zstd                       # build it and what it needs
./zig-out/bin/dkbuild world                          # everything that is out of date
./zig-out/bin/dkbuild image images/dkde.toml         # make an ISO
```

`dkbuild --help` lists the commands and `dkbuild COMMAND --help` (or `dkbuild help COMMAND`) shows the options of one; both print to the standard output and exit 0. A wrong command line prints that command's help on the standard error and exits 2. The man pages are `dkbuild(1)` and `package.toml(5)`.

You also need a signing key for your repository; the README shows how to make one.

## Rules worth knowing

- Builds never use the network. `fetch` downloads and checks everything first.
- A package is rebuilt when its recipe, patches, files or a dependency changes.
- Images are described by a file in `images/`: the packages, services, users and how the live system starts.
