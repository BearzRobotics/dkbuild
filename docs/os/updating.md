# Updating and installing software (apk)

FenrirOS uses `apk` (apk-tools 3). It reads its repositories from `/etc/apk/repositories`: one per line, a path to a `Packages.adb` or a URL.

**An installed system has no repository configured yet** (every line in the file is a comment). There is no public package server; the repository is the build
machine's `repo/` directory. Until there is a real host, a machine is pointed at a repository by hand.

## Test setup (2026-12-02)

The build PC serves its repository over HTTP on the local network (`tests/serve-repo.sh start`, which runs `python3 -m http.server`, read-only, on its LAN address), and the machine names it on the
command line. Nothing is written to `/etc/apk/repositories` (except in the dkde-devel and WSL dkde-devel test images, which carry the line `http://<dev PC address>:8080/x86_64/Packages.adb`; `tests/release-check.sh` fails until it is replaced by a real host). After a tree move run `tests/serve-repo.sh restart`:

```
R=http://<build PC>:8080/x86_64/Packages.adb
apk --repository $R update
apk --repository $R list -u                  # what would be upgraded
apk --repository $R upgrade --simulate       # what an upgrade would do
apk --repository $R add -u dklilo dklilo-doc # upgrade chosen packages
apk --repository $R add flatpak              # install a package
```

To make it permanent, add the URL as a line to `/etc/apk/repositories`. Keep the signing key (`/etc/apk/keys/dkbuild-signing.rsa.pub`, installed with the system);
packages are checked against it.

## What an upgrade changes, and what it leaves alone

- It replaces the package's files (programs, libraries, data) and runs the package's install scripts and triggers.
- It does not reinstall the boot loader, rewrite `/boot/dklilo.conf`, or change files you edited in `/etc` (see `apk audit`; packages keep your version).
- A `linux` upgrade installs the new kernel and modules; the loader finds it through `/boot/dklilo.conf` (see boot-loader.md).

## After an upgrade: configuration files, restarts, the initramfs

- Files you changed in `/etc` keep your version; the package's new one is left as `FILE.apk-new`. `dksysconf configs` lists them and lets you keep, override, diff or edit (selinux.md).
- A running program keeps using the files it started with. `dksysconf restarts` shows which services and processes run replaced files, and whether a newer kernel is installed; restart services with `dinitctl restart NAME`, reboot for a kernel or init.
- When a package changes what goes into the initramfs (a `dkinitramfs` hook, the SELinux policy, the splash theme), `dksysconf` remakes the initramfs of the distribution's kernels. Kernels you built yourself are left alone (kernels.md).
- Not there yet: a snapshot before an upgrade and a way back (btrfs and ZFS first). The design is in `ai/DKSYSCONF-SPEC.md` of the dksysconf repository; until it is built, nothing is rolled back for you.
- Without a network: repository-iso.md.

## Checked

- 2026-12-02, GMKtec G3S, installed from `dkde-devel-20261202-0749`: `apk update` from the build PC's repository; `apk list -u`; `apk upgrade --simulate` for the whole
  system (70 changes, including the kernel); a real upgrade of `dklilo` and `dklilo-doc`; real installs of `bear` and `flatpak` (28 packages), after which the user
  installed Pinta and Steam from Flathub and ran both.
- Not checked: a real full upgrade including the kernel and a reboot on it; removing packages; `apk` with a repository line in the file.
- `apk --help` printed "built without help" in apk-tools 3.0.11 r3 (the manual page was fine); fixed in r4 (not built yet when this was written).
