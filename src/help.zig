//! Help text: `dkbuild --help` (the commands), `dkbuild COMMAND --help` (one command in full) and `dkbuild help [COMMAND]`.
//! Explicit help goes to standard output with exit status 0; a wrong command line prints the same text to standard error with status 2.
//! tests/manpage-check.dksh compares the options named here and in src/main.zig with docs/manpages/dkbuild.1.md.

const std = @import("std");

pub const top =
    \\dkbuild - build apk packages from TOML recipes inside an unprivileged sandbox
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] COMMAND [ARGUMENTS]
    \\    dkbuild COMMAND --help        all the options of one command
    \\    dkbuild help [COMMAND]        the same
    \\
    \\COMMANDS:
    \\  Recipes
    \\    check [NAME|FILE.toml]...     validate recipes (all of them if none given)
    \\    fetch [NAME]...               download sources into cache/sources and check them
    \\    graph NAME...                 print the build order for packages
    \\    outdated [--bump] [--arch=A]  recipes changed since their last build without a release bump
    \\    upstream [NAME]...            which recipes have a newer upstream release
    \\    licenses [--json FILE]        which recipes are free software, which are not, and which licences are unclassified
    \\    import-cbuild TEMPLATE...     convert Chimera cbuild templates into draft recipes
    \\    hackage-lock, python-lock, yarn-lock
    \\                                  write the pinned lock files of the hackagedeps, pydeps and npmdeps options
    \\  Building
    \\    pkg NAME...                   build packages and the dependencies in the tree
    \\    world                         build every recipe in the tree that is out of date
    \\    enqueue [NAME]...             ask a running pkg or world to build these next
    \\    prune                         remove superseded packages from repo/ and rebuild the index
    \\    catalog                       write the signed catalog.json (the packages' desktop entries) and licenses.json (free or not)
    \\  Images and discs
    \\    image FILE.toml               make a root filesystem, tarball, squashfs or live ISO from repo/
    \\    discs FILE.toml               write the repository or the sources as ISO images
    \\  The build machine
    \\    doctor                        check that this machine can run dkbuild; print the fixes
    \\    bootstrap-root IMAGE          unpack the build machine into rootfs/dkrescue
    \\
    \\GLOBAL OPTIONS:
    \\    --tree DIR                    the project root; default: the current directory. Must come before the command.
    \\    -h, --help                    show this text (or, after a command, that command's help) and exit 0.
    \\
    \\ENVIRONMENT:
    \\    HOME (default signing key ~/.config/dkbuild/signing.rsa), PATH, DKBUILD_FAST_WORK (a faster disk for build
    \\    roots), NO_COLOR.
    \\
    \\EXIT STATUS:
    \\    0 success; 1 a recipe or image is invalid, a build or check failed, another dkbuild holds the tree lock;
    \\    2 wrong command line (this text is then printed on standard error).
    \\
    \\EXAMPLES:
    \\    dkbuild check                      validate every recipe
    \\    dkbuild pkg --dry-run llvm         what building llvm would do; builds nothing
    \\    dkbuild pkg zstd                   build zstd and what it needs
    \\    dkbuild image images/base.toml     make the base image
    \\
    \\DOCUMENTATION:
    \\    man dkbuild    man package.toml    SPEC.md in the source tree
    \\
;

const pkg_options =
    \\    -j N                 parallel jobs per build; default: the number of CPUs. A recipe's jobs:N option can lower
    \\                         this, never raise it.
    \\    -P N                 builds at once; default 1. A recipe with jobs:N (LLVM, Zig) runs alone. Each build gets
    \\                         the full -j. With N above 1 each build's output is printed whole when it ends.
    \\    --key FILE           RSA key that signs the packages; default ~/.config/dkbuild/signing.rsa
    \\    --no-check           skip every recipe's check step (first bring-up builds)
    \\    --stage2             build in rootfs/stage2 and install each recipe's declared dependencies into it with
    \\                         apk, so an undeclared dependency fails the build. Needs rootfs/stage2 (see
    \\                         bootstrap-root).
    \\    --keep-going         when a build fails keep building what does not need it; list the failed and skipped
    \\                         recipes at the end (also written to logs/ARCH/last-run.txt). A recipe changed without a
    \\                         release bump is listed instead of stopping the run.
    \\    --force              rebuild even when up to date, every package in the run included
    \\    --twice              build each package a second time from a clean root and compare; differing builds fail
    \\                         and nothing is published. Doubles the time.
    \\    --dry-run            print the plan and build nothing (implies --keep-going). Exit 1 when a release bump or a
    \\                         fetch is missing. Needs the tree lock.
    \\    --arch=ARCH          x86_64, aarch64 or riscv64; default: the host's. Another architecture is refused today.
    \\    --color=WHEN         auto (default: only on a terminal), always (keeps colors in a pipe) or never
    \\
;

pub const pkg =
    \\dkbuild pkg - build packages
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] pkg [OPTIONS] NAME...
    \\
    \\Builds the named packages, their run-time dependencies and any build dependencies that are missing or out of date,
    \\in a sandbox (no network, no access to /home), and writes signed apk packages into repo/ARCH/. Up-to-date
    \\packages are skipped. A recipe changed without a release bump is not built (see: dkbuild outdated --bump).
    \\
    \\OPTIONS:
++ "\n" ++ pkg_options ++
    \\    --keep-root          keep the build root under work/NAME/ for inspection (large: delete it when done)
    \\    --reuse-root         continue ONE package's build in the tree an earlier --keep-root or --reuse-root left in
    \\                         work/NAME/ (patch and setup steps are skipped; they already ran). Exactly one NAME; not
    \\                         with --twice. Without a kept tree it builds clean and keeps the tree.
    \\    --queue-child        not for hand use: the pkg a run starts for the names queued with enqueue
    \\
    \\EXAMPLES:
    \\    dkbuild pkg zstd                       build zstd and what it needs
    \\    dkbuild pkg -j 4 --keep-going foo bar  at most 4 jobs; carry on past failures
    \\    dkbuild pkg --keep-root brave          stopped part-way? then:
    \\    dkbuild pkg --reuse-root brave
    \\
    \\EXIT STATUS: 0 built (or up to date); 1 a build failed or was skipped, a recipe is invalid, or another dkbuild holds
    \\the tree lock; 2 wrong command line (no NAME, unknown architecture, --reuse-root misuse).
    \\
;

pub const world =
    \\dkbuild world - build everything that is out of date
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] world [OPTIONS]
    \\
    \\Builds every recipe in the tree that is out of date, in dependency order. It takes no package names (use pkg).
    \\It plans from the recipes as they are when it starts; add to a run that is going on with: dkbuild enqueue NAME.
    \\
    \\OPTIONS:
++ "\n" ++ pkg_options ++
    \\    --keep-root          keep each build root under work/NAME/ (very large for a whole world: avoid)
    \\
    \\EXAMPLES:
    \\    dkbuild world --dry-run                  the plan
    \\    dkbuild world --keep-going --color=always > world.log 2>&1
    \\
    \\EXIT STATUS: as pkg.
    \\
;

const texts = [_]struct { name: []const u8, text: []const u8 }{
    .{ .name = "check", .text =
    \\dkbuild check - validate recipes
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] check [NAME | FILE.toml]...
    \\    dkbuild [--tree DIR] check --repo
    \\
    \\Checks required fields, known keys, safe names and versions, checksums, that patches exist, that a recipe lives in
    \\packages/LETTER/NAME/, and that dependencies resolve without cycles. With no argument all recipes are checked and a
    \\package name published by two recipes is an error. A file given by path is only parsed. A dependency that no
    \\recipe provides is not an error (it comes from the build machine).
    \\
    \\A source whose `name` carries a version its url does not have is an error: the name was left behind by a version bump
    \\(tika-server-standard-4.2.0.zip for a 4.3.0 url), and the build would look for a file of that name.
    \\
    \\--repo checks the built packages instead (repo/ARCH/Packages.adb): the newest package of each name must find every
    \\library and package it depends on. One built against a library that has since moved to a new soname (ICU 78 to 79)
    \\cannot be installed, and an image with it stops at apk's "unable to select packages"; nothing in its recipe changed,
    \\so the world does not rebuild it. They are listed by recipe with the `dkbuild enqueue` line that rebuilds them;
    \\packages needing one that is not built (yet) are listed apart: build that one.
    \\
    \\EXAMPLES:
    \\    dkbuild check              every recipe
    \\    dkbuild check zstd xz      two recipes, by name
    \\    dkbuild check --repo       what in repo/ needs a rebuild
    \\
    \\EXIT STATUS: 0 all ok ("N recipe(s) ok"); 1 a problem, printed as NAME: message; with --repo 2 the index could not
    \\be read.
    \\
    },
    .{ .name = "fetch", .text =
    \\dkbuild fetch - download sources
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] fetch [NAME]...
    \\
    \\Downloads the named recipes' sources (all if none) into cache/sources/, named by SHA-256, and verifies them. Makes
    \\snapshot: sources and vendors the dependency stores in cache/. This is the only step with network access besides
    \\the sandboxed restore runs of gradledeps, mavendeps and nugetdeps recipes. May run beside a build.
    \\
    \\EXAMPLES:
    \\    dkbuild fetch              everything not fetched yet
    \\    dkbuild fetch brave        one recipe (a snapshot source needs nodejs built in repo/)
    \\
    \\EXIT STATUS: 0 fetched and verified; 1 a download, checksum or vendoring step failed.
    \\
    },
    .{ .name = "enqueue", .text =
    \\dkbuild enqueue - add packages to a running build
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] enqueue [NAME]...
    \\
    \\Asks a pkg or world that is running in this tree to build the named packages next. The run starts nothing new, lets
    \\its running builds end, builds the queued names, then starts its own command again from a fresh plan. With no name
    \\it only asks for a new plan from the recipes as they are now (for recipes edited since the run began).
    \\NAME may contain letters, digits and . _ + - and must not begin with - or . ; queued names are files in
    \\work/queue/ (delete one to withdraw it before the run has seen it).
    \\
    \\With no pkg or world running here it queues nothing and exits 1, so a name is never applied to a later run.
    \\
    \\EXAMPLES:
    \\    dkbuild enqueue kate ark
    \\    dkbuild enqueue                  re-plan after editing recipes
    \\
    \\EXIT STATUS: 0 queued; 1 no run to queue into, or the name or the queue directory is unusable.
    \\
    },
    .{ .name = "pkg", .text = pkg },
    .{ .name = "world", .text = world },
    .{ .name = "image", .text =
    \\dkbuild image - make an image from repo/
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] image [OPTIONS] FILE.toml
    \\
    \\Makes a root directory, tarball, squashfs or live ISO in out/NAME/ from the packages in repo/, as FILE.toml
    \\(images/*.toml) describes (SPEC.md 8). A failed run leaves the old out/NAME/ in place. The image name "archive" is
    \\not allowed (out/archive/ keeps the dated ISOs).
    \\
    \\OPTIONS:
    \\    -v, --verbose        list the packages asked for and show the run as it happens; otherwise only the log has it
    \\    --date               also keep an ISO as out/archive/FenrirOS-vN-NAME-YYYYMMDD-HHMM.iso (N: file RELEASE, default 0)
    \\    --tag TEXT           keep it as out/archive/FenrirOS-vN-NAME-TEXT-YYYYMMDD-HHMM.iso (implies --date; TEXT: 1 to 40 of
    \\                         letters, digits and - _ . +)
    \\    --fetch              only download what the image needs from the other repositories in its `sources` into
    \\                         cache/images/ARCH/ (the one step with the network); making the image never downloads
    \\    --chroot             a shell in the root on the terminal before it is packed; the files changed are listed
    \\                         (out/NAME/chroot-changes.txt); `touch /ABORT-IMAGE` then exit makes nothing
    \\    --test               run dktest over the finished root before it is packed (dktest is laid in an overlay that is
    \\                         thrown away, not in the image); a failed package stops the image; out/NAME/dktest.json
    \\
    \\EXAMPLES:
    \\    dkbuild image images/base.toml
    \\    dkbuild image -v --date images/dkde-devel.toml
    \\    dkbuild image --tag beta1 images/dkde.toml
    \\    dkbuild image --fetch images/myspin.toml && dkbuild image images/myspin.toml    (docs/custom-images.md)
    \\
    \\EXIT STATUS: 0 made; 1 the file is invalid, a package is missing, or the image could not be made or kept.
    \\
    },
    .{ .name = "discs", .text =
    \\dkbuild discs - write the repository or the sources as ISO images
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] discs [OPTIONS] FILE.toml
    \\
    \\Writes the repository (kind = "repo") or the sources (kind = "source") that FILE.toml describes as ISO images in
    \\out/NAME/. A source set carries the named source tarballs and every dependency store in cache/. A repository set
    \\stops when a recipe has only older packages in repo/, unless the file says unbuilt = "skip". A file holding the
    \\private signing key stops either kind.
    \\
    \\OPTIONS:
    \\    --media M            override the file's medium: usb (one image), cd, dvd, dvd-dl, bd25, bd50 or bd100
    \\    --key FILE           the private key that signs the set (index and MANIFEST); its public half must be in
    \\                         keys/. A missing file is an error. No disc carries this key. Default: the usual
    \\                         signing key; a source set is made unsigned if that is missing.
    \\
    \\EXIT STATUS: 0 written; 1 the file is invalid or the set cannot be made.
    \\
    },
    .{ .name = "catalog", .text =
    \\dkbuild catalog - write the signed catalog.json
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] catalog [--rebuild] [--key FILE]
    \\
    \\Writes catalog.json and its .sig next to the repository index in repo/ARCH/: the desktop entries of the packages,
    \\for software stores. Also licenses.json (and .sig): which packages are free software, for every recipe (`dkbuild licenses`).
    \\A build does this for what it publishes; use catalog after packages were added another way.
    \\No tree lock: it may run beside a build.
    \\
    \\OPTIONS:
    \\    --rebuild            first look into packages that have no record yet (repo/ARCH/.catalog/), in the sandbox;
    \\                         slow on a large repository
    \\    --key FILE           the key that signs catalog.json; default ~/.config/dkbuild/signing.rsa
    \\
    \\EXIT STATUS: 0 written; 1 failed.
    \\
    },
    .{ .name = "prune", .text =
    \\dkbuild prune - remove superseded packages
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] prune [--dry-run] [--key FILE]
    \\
    \\Removes packages from repo/ that their recipe no longer builds, once its present version is built, and rebuilds the
    \\index. Packages no recipe provides are reported and left. Also prunes the Rust, Zig, Go and gem dependency lists
    \\and stores, and cargo's extracted copies. Refuses to run while a fetch or build does, and removes nothing while a
    \\recipe fails to load.
    \\
    \\OPTIONS:
    \\    --dry-run            say what would be removed and remove nothing
    \\    --key FILE           key that signs the rebuilt index; default ~/.config/dkbuild/signing.rsa
    \\
    \\EXIT STATUS: 0 done; 1 refused (a recipe fails, another dkbuild or a fetch is running) or failed.
    \\
    },
    .{ .name = "outdated", .text =
    \\dkbuild outdated - recipes changed without a release bump
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] outdated [--bump] [--arch=ARCH]
    \\
    \\Lists recipes whose recipe, patches, files or scripts changed since they were built, at the same version and
    \\release. pkg and world refuse these. Prints "nothing changed without a release bump" when there are none.
    \\
    \\OPTIONS:
    \\    --bump               raise release in each listed recipe's package.toml by one
    \\    --arch=ARCH          compare that architecture's records; default: the host's
    \\
    \\EXIT STATUS: 0 listed (a list is not an error); 2 wrong command line.
    \\
    },
    .{ .name = "hackage-lock", .text =
    \\dkbuild hackage-lock - pin Haskell dependencies
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] hackage-lock FREEZE-FILE [-o FILE]
    \\
    \\Writes a hackagedeps lock (pinned Hackage tarballs and .cabal revisions) from a cabal freeze file. Uses the network
    \\and the host's python3.
    \\
    \\OPTIONS:
    \\    -o FILE              the lock file to write; default files/hackage.lock
    \\
    \\EXIT STATUS: that of the helper script (0 written).
    \\
    },
    .{ .name = "python-lock", .text =
    \\dkbuild python-lock - pin Python dependencies
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] python-lock INPUT [-o FILE]
    \\
    \\Writes a pydeps lock (pinned PyPI files: pure-Python wheels, else source distributions) from a uv.lock, a
    \\pylock.toml or a requirements file. Uses the network and the host's python3.
    \\
    \\OPTIONS:
    \\    -o FILE              the lock file to write; default files/python.lock
    \\
    \\EXIT STATUS: that of the helper script (0 written).
    \\
    },
    .{ .name = "yarn-lock", .text =
    \\dkbuild yarn-lock - pin a yarn project's packages
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] yarn-lock YARN.LOCK [-o FILE]
    \\
    \\Pins a yarn lockfile's packages for npmdeps (yarn 2 and later: tarball URLs and integrity from the npm registry).
    \\Uses the network and the host's python3.
    \\
    \\OPTIONS:
    \\    -o FILE              the lock file to write; default files/yarn.package-lock.json
    \\
    \\EXIT STATUS: that of the helper script (0 written).
    \\
    },
    .{ .name = "licenses", .text =
    \\dkbuild licenses - which recipes are free software
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] licenses [--json FILE] [--check]
    \\
    \\Judges every recipe's `license` (an SPDX expression) against the licences the FSF and OSI accept: free, or not. licenses.toml
    \\(project root) holds reviewed verdicts that win over the licence: [name] status = "free" or "nonfree", reason = "...". A licence
    \\the list does not know ("custom", a misspelling) is reported as unclassified: review it and add a verdict. Changes no recipe,
    \\uses no network.
    \\
    \\OPTIONS:
    \\    --json FILE          write {package, license, status, reason} for every recipe and its declared subpackages
    \\    --check              exit 1 when any licence is unclassified
    \\
    \\EXIT STATUS: 0; with --check, 1 when something is unclassified.
    \\
    },
    .{ .name = "upstream", .text =
    \\dkbuild upstream - which recipes have a newer upstream release
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] upstream [--all] [--refresh] [--notify] [NAME]...
    \\
    \\Checks GitHub, GitLab, SourceForge, GNOME, KDE, PyPI, crates.io, CPAN and directory listings for each recipe (or the
    \\named ones). Changes no recipe. upstream.toml holds per-package overrides. Pre-releases are not reported unless a
    \\package has prerelease = true there. Uses the network and the host's python3.
    \\
    \\OPTIONS:
    \\    --all                also list what could not be checked
    \\    --refresh            ignore the cached results (kept 12 hours)
    \\    --notify             send a desktop notification when there are updates
    \\
    \\EXIT STATUS: that of the helper script.
    \\
    },
    .{ .name = "graph", .text =
    \\dkbuild graph - the build order
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] graph NAME...
    \\
    \\Prints the packages (and what they need) in the order they would be built. A dependency that no recipe provides is
    \\an error.
    \\
    \\EXAMPLE:
    \\    dkbuild graph zstd
    \\
    \\EXIT STATUS: 0 printed; 1 a name or dependency has no recipe.
    \\
    },
    .{ .name = "import-cbuild", .text =
    \\dkbuild import-cbuild - convert Chimera cbuild templates
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] import-cbuild [--out DIR] [--force] TEMPLATE.py | DIR ...
    \\
    \\Converts Chimera Linux cbuild templates (template.py) into draft recipes with a list of what needs review. Linked
    \\patches and files are taken from inside the template tree only; what is left out is a TODO in the draft. Drafts are
    \\not placed in packages/ automatically (see docs/decisions/0002).
    \\
    \\OPTIONS:
    \\    --out DIR            where drafts are written; default imported/ (--out=DIR also works)
    \\    --force              replace a draft that is already there
    \\    --                   end of options (for a path that begins with -)
    \\
    \\EXIT STATUS: 0 converted; 1 a template failed.
    \\
    },
    .{ .name = "doctor", .text =
    \\dkbuild doctor - check this machine
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] doctor
    \\
    \\Checks the host: programs, user namespaces, overlayfs, disk space and the signing key. Prints the fix for each
    \\failure. Changes nothing.
    \\
    \\EXIT STATUS: 0 "ok: this machine can run dkbuild"; 1 a problem was found.
    \\
    },
    .{ .name = "bootstrap-root", .text =
    \\dkbuild bootstrap-root - unpack the build machine
    \\
    \\USAGE:
    \\    dkbuild [--tree DIR] bootstrap-root [--force] [--dest DIR] IMAGE
    \\
    \\Unpacks the stage 0 build machine from IMAGE (the DKRescue ISO, its rootfs.sfs, or a root tarball; detected by
    \\content) into rootfs/dkrescue/ and checks it runs. With --dest rootfs/stage2 and a tarball made from
    \\images/stage2-root.toml it makes the root that pkg --stage2 uses.
    \\
    \\OPTIONS:
    \\    --dest DIR           unpack into DIR instead of rootfs/dkrescue/
    \\    --force              replace an existing root
    \\
    \\EXIT STATUS: 0 unpacked and checked; 1 failed.
    \\
    },
};

/// The help of one command, or null for a name that is no command.
pub fn forCommand(name: []const u8) ?[]const u8 {
    for (texts) |t| if (std.mem.eql(u8, t.name, name)) return t.text;
    return null;
}
