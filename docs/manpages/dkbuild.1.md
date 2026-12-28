% DKBUILD(1) Version 0.1 | dkbuild Manual
% Dakota Keeler and contributors
% 2026-11-26

NAME
dkbuild - build apk packages from TOML recipes inside an unprivileged sandbox

SYNOPSIS
dkbuild [--tree DIR] COMMAND [ARGUMENTS]

dkbuild [-h | --help]

dkbuild help [COMMAND]

dkbuild COMMAND --help

dkbuild check [NAME | FILE.toml]...

dkbuild fetch [NAME]...

dkbuild enqueue [NAME]...

dkbuild pkg [-j N] [-P N] [--key FILE] [--keep-root | --reuse-root] [--no-check] [--stage2] [--keep-going] [--force] [--twice] [--dry-run] [--arch=ARCH] [--color=WHEN] NAME...

dkbuild world [-j N] [-P N] [--key FILE] [--keep-root] [--no-check] [--stage2] [--keep-going] [--force] [--twice] [--dry-run] [--arch=ARCH] [--color=WHEN]

dkbuild image [-v | --verbose] [--date] [--tag TEXT] FILE.toml

dkbuild discs [--media M] [--key FILE] FILE.toml

dkbuild catalog [--rebuild] [--key FILE]

dkbuild prune [--dry-run] [--key FILE]

dkbuild outdated [--bump] [--arch=ARCH]

dkbuild hackage-lock FREEZE-FILE [-o FILE]

dkbuild python-lock INPUT [-o FILE]

dkbuild yarn-lock YARN.LOCK [-o FILE]

dkbuild licenses [--json FILE] [--check]

dkbuild upstream [--all] [--refresh] [--notify] [NAME]...

dkbuild graph NAME...

dkbuild import-cbuild [--out DIR] [--force] TEMPLATE.py | DIR...

dkbuild doctor

dkbuild bootstrap-root [--force] [--dest DIR] IMAGE

DESCRIPTION
dkbuild reads package recipes from the tree (**packages/**), builds each one in a user, mount, PID, network, UTS and IPC namespace on an overlay of the build machine (stage 0), splits and scans the result, and writes signed apk packages into **repo/**. It also makes images and disc sets from that repository. It needs no root privileges. See **SPEC.md** for the design; this page describes what is implemented.

There is no **shell** command (SPEC.md 10).

Help: **dkbuild --help** (or **-h**, or **dkbuild help**) lists the commands; **dkbuild COMMAND --help** (or **dkbuild help COMMAND**) shows that command's options, defaults, examples and exit statuses. Explicit help is written to standard output and the exit status is 0; it reads no tree, takes no lock and needs no network. A wrong command line (no command, an unknown command, a missing operand, an unknown option) prints the same text on standard error and exits with status 2.

Two more arguments exist for dkbuild's own use and are not commands to run by hand: **crate-key DIR** (prints the store key of one vendored crate; the cargo vendoring script calls it) and the sandbox entry point that dkbuild starts by running itself again inside a namespace. Likewise **pkg --queue-child** is the **pkg** that a run starts for the names queued with **enqueue**: it ends with status 75 when more is queued, so the run that started it builds old and new names together.

HOW A BUILD FLOWS

    packages/x/NAME/package.toml          cache/sources/<sha256>
              |                                   |  (dkbuild fetch)
              v                                   v
      dkbuild pkg NAME: plan the dependencies, in build order
              |
              v   for each package, in a sandbox (no network, no /home):
      +-----------------------------------------------+
      | build root = overlay on rootfs/dkrescue       |
      |   (or rootfs/stage2 with --stage2)            |
      |   + the recipe's dependencies from repo/      |
      | unpack -> patch -> setup -> build -> check    |
      |   -> install into a package directory         |
      +-----------------------------------------------+
              |  split into main and -dev/-doc/... packages, scan
              v
      repo/ARCH/NAME-VERSION-rN.apk + signed index + NAME.dkhash
              |
              v
      dkbuild image / discs / catalog   (read repo/, write out/)

The overlay's writable layer is thrown away after each build unless **--keep-root** or **--reuse-root** keeps it.

CONVENTIONS
Bold is literal. Upper case is a value you supply. [item] is optional, item... repeats.

COMMANDS
check
Validates recipes: required fields, known keys, safe names and versions, checksums present, patches exist, no dependency cycles, a recipe lives in **packages/LETTER/NAME/**, and (with no argument) no package name published by two recipes. A dependency that no recipe provides is not an error. With no argument, all recipes. A name or a **.toml** path may be given; a file given by path is only parsed.

fetch
Downloads the named recipes' sources (all if none) into **cache/sources/**, named by SHA-256, and verifies them. Makes **snapshot:** sources and vendors the dependency stores in **cache/** (SPEC.md 5.3, 7.4). A snapshot script runs in the sandbox on **rootfs/dkrescue/**, with the network; those for Brave and Electron also need **nodejs** built in **repo/**. The Gradle, Maven and NuGet stores are not filled here: a build fills them, once per source.

pkg
Builds the named packages, their run-time dependencies, and any build dependencies that are missing or out of date, with whatever else goes into the build root of anything it builds. Up-to-date packages are skipped. One package builds at a time unless **-P** is given.

A package whose recipe changed without a release bump is not built: dkbuild stops and says so (or, with **--keep-going**, lists it and goes on). Raise **release** by hand or with **dkbuild outdated --bump**. A build for another architecture than the host's is refused (cross builds are not implemented; exit 1). Unknown architecture names exit 2.

world
Builds every recipe in the tree that is out of date. It takes no package names (that is a usage error, exit 2). It plans from the recipes at the start; use **enqueue** to add to a run that is going on.

enqueue
Asks a **pkg** or **world** that is running in this tree to build the named packages next. With no name it only asks the run to make a new plan from the recipes as they are now (for recipes you edited since it began). The run starts nothing new, lets its running builds end, builds the queued names, then starts its own command again from a fresh plan, so what has been built is seen as up to date. Names may contain letters, digits and . _ + - and may not begin with - or .; a name no recipe provides is reported as "NAME: not in the tree" when the queued build starts. With no run going on, **enqueue** queues nothing and exits 1 ("no pkg or world is running in this tree"), because a queued name would otherwise be applied to some later, unrelated run. Queued names are files in **work/queue/**; delete a file there to withdraw it before the run has seen it.

image
Makes an image from **repo/** as described by FILE.toml (**images/**): a root directory, tarball, squashfs or live ISO in **out/NAME/**. A failed run leaves the old **out/NAME/** in place. The name **archive** is not allowed for an image, because **out/archive/** keeps the dated ISOs. See SPEC.md 8 for the file's keys.

catalog
Writes the signed **catalog.json** (and its **.sig**) next to the repository index in **repo/ARCH/**: the desktop entries of the packages, for software-store applications. A build does this itself for what it publishes; use **catalog** after packages were added another way. With **--rebuild** it first looks into packages that have no record yet (**repo/ARCH/.catalog/**), in the sandbox, listing a package's paths and unpacking only one that has **usr/share/applications**. It takes no tree lock, so it may run beside a build.

discs
Writes the repository or the sources, as described by FILE.toml (**kind** = "repo" or "source"), as ISO images in **out/NAME/**. A source set carries the named source tarballs and every dependency store in **cache/** (SPEC.md 8). A file with the contents of the private signing key stops either kind. A repository set also stops when a recipe has only older packages in **repo/**, unless the file says **unbuilt = "skip"**.

prune
Removes packages from **repo/** that their recipe no longer builds, once its present version is built, and rebuilds the index. Packages no recipe provides are reported and left. Also prunes the Rust, Zig, Go and gem dependency lists and stores, and cargo's extracted copies. It refuses to run while a fetch or build does, and removes nothing while a recipe fails to load.

outdated
Lists recipes whose recipe, patches, files or scripts changed since they were built, with the same version and release (those are the ones **pkg** and **world** refuse). With nothing to report it prints "nothing changed without a release bump". It builds nothing.

hackage-lock, python-lock, yarn-lock
Write the pinned lock files of the **hackagedeps** and **pydeps** options, and the **yarn.package-lock.json** that **npmdeps** reads for a yarn project (SPEC.md 7.4). These use the network and the host's **python3**.

upstream
Reports recipes that have a newer upstream release. It changes no recipe. **upstream.toml** holds per-package overrides.

Pre-releases are never reported unless a package has **prerelease = true** there. They are recognised by words (alpha, beta, rc, dev, pre, preview, snapshot, nightly, test, canary) and, for git tags, directory listings, SourceForge and GNOME, by numbers: a part after the first that is 90-99 or 900-999 with no release among the nine numbers below it (2.4.99 after 2.4.4), unless the recipe's version is already numbered that way. A pre-release that only a forge's release page marks as one is not recognised: use **ignore**.

licenses
Judges every recipe's **license** (an SPDX expression) against the licences the FSF and OSI accept: free or not. **licenses.toml** at the top of the tree holds reviewed verdicts that win over the licence. A licence the list does not know is reported as unclassified. **--json FILE** writes {package, license, status, reason} for every recipe and its declared subpackages; **--check** exits 1 when any licence is unclassified. Changes no recipe, uses no network.

graph
Prints the build order for the named packages. A dependency that no recipe provides is an error.

import-cbuild
Converts Chimera Linux **cbuild** templates (**template.py**) into draft recipes with a list of what needs review. Output goes to **imported/** unless **--out** (or **--out=DIR**) is given. A draft that is there already is replaced only with **--force**. Linked patches and files are taken from inside the template tree only; what is left out is a TODO in the draft. Drafts are not placed in **packages/** automatically.

doctor
Checks the host: programs, user namespaces, overlayfs, disk space, signing key. Prints the fix for each failure.

bootstrap-root
Unpacks the stage 0 build machine from IMAGE (the DKRescue ISO, its **rootfs.sfs**, or a root tarball; detected by content) into **rootfs/dkrescue/** and checks it runs. With **--dest rootfs/stage2** and a tarball made from **images/stage2-root.toml** it makes the root that **--stage2** builds use.

OPTIONS
Global
--tree DIR
: Use DIR as the project root. Default: the current directory. Must come before the command.

-h, --help
: Print the command list, or after a command that command's help, on standard output and exit 0. **help** and **help COMMAND** do the same.

pkg and world
-j N
: Parallel jobs per build. A recipe's **jobs:N** option can lower this, never raise it.

-P N
: Run up to N builds at once (default 1). A build starts once every in-tree package its build root needs is built; when one of those fails, it is skipped. Each build gets the full **-j**. A recipe with a **jobs:N** option (LLVM, Zig) is heavy and runs alone: it waits for the running builds to end, and nothing starts beside it. With N above 1, each build's output is printed whole when it ends, after a **--> NAME: started** line when it begins.

--arch=ARCH
: The architecture to build: **x86_64**, **aarch64** or **riscv64**. Default: the host's. Only the host's can be built today; another is refused with exit 1. Also accepted by **outdated** (it selects whose records are compared).

--dry-run
: Print the plan and build nothing: the recipes that would be built, in build order, with the reason (never built, new release or version, **--force**), the sources not fetched yet, and the recipes edited without a release bump (several are listed, not only the first). A recipe that is up to date is only counted: whether it is rebuilt depends on what its dependencies produce in the run. Exit status 1 when a release bump or a fetch is missing, else 0. Implies **--keep-going**, so the plan lists every problem. Needs the tree lock, so while another **pkg**, **world** or **prune** runs in the tree it stops with "another dkbuild ... is working in this tree" (exit 1).

--keep-going
: When a build fails, keep building what does not need it, and list the failed and skipped recipes at the end. A recipe changed without a release bump is listed too instead of stopping the run. The same lists are written to **logs/ARCH/last-run.txt**, with or without this option.

--key FILE
: RSA key used to sign packages. Default: **~/.config/dkbuild/signing.rsa**. Also accepted by **prune** and **discs**.

--keep-root
: Keep the build root under **work/NAME/** after the build, for inspection. It is large (Brave's was about 44 GB); delete **work/NAME/** when done (parts of it can be unreadable to you; they are overlay work directories and harmless).

--reuse-root
: **pkg** with exactly one package: continue that package's build in the tree an earlier **--keep-root** or **--reuse-root** left in **work/NAME/**: the build root's writable layer (dependencies already laid in), the unpacked and patched source and the objects already built, so a very long build (Brave, Chromium) resumes where it stopped. The patch and **setup** steps are left out, since they already ran there. The tree is kept again afterwards. Without a kept tree it says so and builds from scratch. Not with **world** and not with **--twice** (exit 2). A changed recipe is not picked up by the already patched source: for a changed patch or setup, build clean.

--stage2
: Build in **rootfs/stage2** (the base build set only, with an apk database) and install each recipe's declared dependencies into it with **apk add**, so a dependency a recipe forgot to declare makes the build fail instead of being found on the DKRescue root by accident (SPEC.md 7.3). Without **rootfs/stage2** it stops and prints how to make it.

--twice
: Build every package a second time from a clean build root and compare what the two builds produced (the files and their hashes). If they differ the build fails with "not reproducible: two builds of the same recipe differ; nothing is published" and lists up to 20 differing entries from each side; if they match, it prints "both builds came out the same" and publishes. Doubles the time. For reproducibility checks.

--no-check
: Skip every recipe's check step. For first bring-up builds, when test suites would take longer than the build.

--force
: Rebuild even when the package is up to date, or when its recipe changed without a release bump. This applies to every package in the run, including dependencies.

--color=auto|always|never
: Colors in the progress lines. **always** keeps them through a pipe (use it for a log you read with **less -R**). **NO_COLOR** in the environment turns colors off unless **--color=always** is given.

image
-v, --verbose
: List the packages asked for and show the run as it happens. Otherwise its output is only in the log.

--date
: For an image that makes an ISO: also keep it as **out/archive/FenrirOS-vN-NAME-YYYYMMDD-HHMM.iso** (N is the first line of the file **RELEASE** at the top of the tree, 0 without one), so the next run does not replace it. Fails after the image was made when the copy cannot be kept.

--tag TEXT
: Keep the ISO as **out/archive/FenrirOS-vN-NAME-TEXT-YYYYMMDD-HHMM.iso** (implies **--date**). TEXT is 1 to 40 letters, digits and - _ . + (it is part of a file name).

discs
--media M
: Override the file's medium: **usb** (one image), **cd**, **dvd**, **dvd-dl**, **bd25**, **bd50** or **bd100**.

--key FILE
: The private key that signs the disc set (the index of a repository set, and the MANIFEST). Its public half must be in **keys/**. A file that does not exist is an error. No disc may carry this key or the default one. Without the option the default is used; a source set is made unsigned if that is missing.

catalog
--rebuild
: Look into packages that have no catalog record yet first (slow on a large repository).

--key FILE
: The key that signs **catalog.json**. Default as for **pkg**.

prune
--dry-run
: Say what would be removed, and remove nothing.

outdated
--bump
: Raise **release** in each listed recipe.

hackage-lock, python-lock, yarn-lock
-o FILE
: The lock file to write. Defaults: **files/hackage.lock**, **files/python.lock**, **files/yarn.package-lock.json**.

upstream
--all
: Also list what could not be checked.

--refresh
: Ignore the cached results (kept 12 hours).

--notify
: Send a desktop notification when there are updates.

import-cbuild
--out DIR
: Where drafts are written. Default: **imported/**.

--force
: Replace a draft that is there already.

bootstrap-root
--dest DIR
: Unpack into DIR instead of **rootfs/dkrescue/**.

--force
: Replace an existing root.

EXIT STATUS
0
: Success.

1
: A recipe or image file is invalid, a build failed or was skipped, or a check failed; another dkbuild holds the tree lock; **enqueue** found no run to queue into; **--dry-run** found a missing release bump or an unfetched source; **doctor** found a problem. The **\*-lock** and **upstream** commands pass on the exit status of their Python script.

2
: Usage error: no command, an unknown command, an unknown or incomplete option, an unknown architecture, or **--reuse-root** with **world** or several packages. For most of these the usage text is printed on standard error.

ENVIRONMENT
HOME
: Locates the default signing key.

PATH
: Where the host programs are found; **doctor** searches it.

DKBUILD_FAST_WORK
: A directory on a faster disk for build roots, used while it has 30 GB free (100 GB for a recipe with **jobs:N**).

NO_COLOR
: Turns colors off.

FILES
packages/LETTER/NAME/package.toml
: A recipe. See **package.toml**(5). **patches/**, **files/** and **scripts/** beside it hold patches, extra files and apk install scripts.

profiles/ARCH.toml
: Per-architecture build settings (triple, CPU, Zig target).

cache/locks/, work/dkbuild.lock
: Locks between dkbuild processes.

work/queue/
: Names queued by **enqueue**, one empty file each, and the marker **_replan**.

rootfs/dkrescue/, rootfs/stage2/
: The build machine (stage 0) and the stage 2 build root.

out/archive/
: Dated ISOs kept by **image --date**.

repo/ARCH/
: Built packages, the signed index, and a **NAME.dkhash** rebuild record for each recipe built.

images/, upstream.toml
: Image and disc-set files; overrides for **upstream**.

cache/
: **sources/** holds downloaded sources; the other directories are the dependency stores and snapshot work directories (SPEC.md 7.4).

logs/ARCH/, work/, rootfs/, out/
: Build logs and run summaries (**last-run.txt**, **runs/**), scratch space, the stage 0 root, and images and discs. These, **cache/** and **repo/ARCH/** are ignored by git, and may be symbolic links to another disk.

contrib/worldloop.sh
: Repeats **prune** and **world --keep-going** until nothing fails; run as a systemd user unit (see its header).

~/.config/dkbuild/signing.rsa
: Private signing key. The matching public key is kept in **keys/**.

EXAMPLES
Check everything, then build one package and what it needs:

    dkbuild check
    dkbuild pkg llvm

Unpack the build machine from the ISO:

    dkbuild bootstrap-root /path/to/dkrescue.iso

Build with fewer jobs:

    dkbuild pkg -j 4 zstd

See the plan first (nothing is built; exit status 1 if a bump or a fetch is missing):

    dkbuild pkg --dry-run llvm

Add a package to a run that is going on, then keep a long build resumable:

    dkbuild enqueue kate
    dkbuild pkg --keep-root brave        # stopped? continue with:
    dkbuild pkg --reuse-root brave

Check that a package builds the same twice, and that it declares its dependencies:

    dkbuild pkg --twice --stage2 zstd

Keep a dated ISO next to the image:

    dkbuild image --date images/dkde-devel.toml

Make an image:

    dkbuild image --verbose images/base.toml

DIAGNOSTICS
Recipe problems print as **NAME: message**. A failed build prints the log path, **logs/ARCH/NAME-VERSION-rN.log**; the log holds the output of every step. An earlier log of the same name is kept as **NAME-VERSION-rN.1.log**, and so on.

TROUBLESHOOTING
error: another dkbuild (pkg, world or prune) is working in this tree
: A run holds **work/dkbuild.lock**. Wait for it, or ask it to build something with **enqueue**. See what runs with **systemctl --user list-units 'dk*'** or **pgrep -a dkbuild**. Stop only a run you started.

error: rootfs/dkrescue is missing
: Unpack the build machine: **dkbuild bootstrap-root /path/to/dkrescue.iso**. **dkbuild doctor** checks the rest of the host.

error: rootfs/stage2 is missing
: Only **--stage2** needs it: **dkbuild image images/stage2-root.toml** then **dkbuild bootstrap-root --dest rootfs/stage2 out/stage2-root/stage2-root.tar.zst**.

needs a release bump
: A recipe changed since it was built at the same version and release. Run **dkbuild outdated** to list them, **dkbuild outdated --bump** to raise **release**, then build again.

error: no pkg or world is running in this tree; nothing was queued
: **enqueue** only talks to a running build. Start one with **dkbuild pkg NAME...**.

error: building for aarch64 on x86_64: cross builds are not implemented yet
: Leave out **--arch** (or use the host's).

A very long build was stopped (Brave, Chromium)
: Build it again with **--reuse-root NAME** (the kept tree is **work/NAME/**). It needs a tree left by **--keep-root** or an earlier **--reuse-root**; without one it starts clean and keeps the tree this time.

SECURITY CONSIDERATIONS
Builds run unprivileged in namespaces with no network, no access to the host's **/home**, their own session and no way to the caller's terminal. Two steps have the network, both sandboxed: the once-per-source restore run of **gradledeps**, **mavendeps** and **nugetdeps** recipes, which writes into an empty staging directory (dkbuild adds from it what the shared store lacks and changes nothing there), and the **snapshot:** scripts, which see only their work directory, log and result. Laying vendored dependencies into a source and packaging run in sandboxes of their own; the signing key is bound read-only only into the layer that signs, which no build wrote to. Further source archives are unpacked apart and moved in without following links. On the host, downloads and vendoring accept only https URLs and plain names from lock files, and run nothing a source names. Sources are verified by SHA-256 before use. Some downloads upstream tools make during a snapshot or restore are not pinned by dkbuild (.NET's source-build preparation, for one). Recipes are code: read third-party recipes before building them.

CONCURRENCY AND ATOMICITY
One package is built at a time by default; **-P** builds several. One **pkg**, **world** or **prune** works in a tree at a time (**work/dkbuild.lock**); downloads and vendoring have locks per source, so **fetch** may run beside a build. A build's packages are staged and put in place together, its record last; a recipe edited while it builds is not recorded as built.

COMPATIBILITY
Linux 5.11 or newer (unprivileged overlayfs). x86_64 is built; aarch64 and riscv64 profiles exist but are unverified.

LIMITATIONS
Builds run on the DKRescue root unless **--stage2** is given and **rootfs/stage2** exists, so without it a forgotten dependency is not caught (SPEC.md 7.3). No cross builds (6); **--arch** other than the host's is refused. **{ git }** sources cannot be fetched (5.3).

SEE ALSO
**package.toml**(5), **SPEC.md**, **docs/roadmap.md**

AUTHOR
Dakota Keeler and contributors.

LICENSE
See the LICENSE file in the source tree.

AVAILABILITY
Source code and issue tracker: https://github.com/BearzRobotics/dkbuild

VERSION
This manual describes the dkbuild in this repository; it is updated with the code.
