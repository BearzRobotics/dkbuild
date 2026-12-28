# Installing and updating software

FenrirOS uses `apk` (apk-tools 3). Repositories are listed in `/etc/apk/repositories`, one per line: a URL, or the path of a `Packages.adb`.

A system installed from a current ISO lists the project's server, `repo.fenriros.dev` (below). If yours lists nothing, add that line, use a repository ISO (repository-iso.md), or add the address of a
server you or someone you know runs. Packages are checked against the keys in `/etc/apk/keys`.

## Rolling release

FenrirOS is a rolling-release Linux distribution. Version numbers identify installation media milestones. Existing installations receive continuous updates through the APK package manager and generally do not require reinstallation when new installation media becomes available.

New installation media is published as needed to incorporate updated software, improve installation reliability, reduce post-installation updates, and support newer hardware.

## Stable and unstable

The repository (`https://repo.fenriros.dev`) has two channels, and `/etc/apk/repositories` says which you follow:

- **stable** is a dated snapshot of the packages that I decided to promote. A fresh install follows it. (None has been made yet: until then this address serves the same packages as unstable, so treat it as untested.)
- **unstable** is every package as soon as the build server has made it. Nobody has tested the set as a whole, so an update can break the system, the desktop or the boot, and you may have to repair it by hand. It is for people who test FenrirOS.

To follow unstable, remove the `#` in front of the `.../unstable/x86_64/Packages.adb` line and run `apk update && apk upgrade`. To go back, put the `#` back and run `apk update && apk upgrade --available`.
`apk upgrade` only updates what is installed; it never adds a package. A package that a newer `base` depends on, such as `dksysconf`, is added when `base` itself is upgraded.

To use another repository once, without changing `/etc/apk/repositories` (a build server on your own network, say), name it on the command line. `--repositories-file /dev/null` leaves the listed
ones out, so the packages can only come from that server:

```sh
sudo apk --repositories-file /dev/null -X http://192.168.1.10:8080/x86_64/Packages.adb upgrade
```

## Everyday commands

```sh
apk update                   # fetch the package lists
apk search editor            # find a package
apk info -a NAME             # what it is and what it needs
apk add NAME                 # install
apk del NAME                 # remove, with dependencies nothing else needs
apk list -u                  # what has an update
apk upgrade --simulate       # what an upgrade would do
apk upgrade                  # do it
apk fix                      # reinstall damaged or missing files
apk audit                    # files changed since installation
```

Desktop applications that are not packaged here come from Flathub (flatpak.md).

## What an upgrade leaves alone

- The boot loader on the disk and `/boot/dklilo.conf`.
- Files you changed in `/etc`: the new version is left beside yours as `FILE.apk-new`.
- Kernels you built yourself.

## Upgrading over SSH

A large upgrade replaces OpenSSH, its libraries and the C library while it runs, and the connection it runs in can drop. On a machine you reach over SSH, start the upgrade inside `tmux` or
`screen` (`apk add tmux`), so that it goes on when the connection drops and you can attach to it again (`tmux attach`). Logging in again works once the upgrade is done.

## After an upgrade

```sh
dksysconf configs      # go through the .apk-new files: keep, replace, compare or edit
dksysconf restarts     # what still runs replaced files, and whether a newer kernel is installed
dinitctl restart NAME  # restart a service; reboot for a new kernel or init
```

The initramfs is rebuilt automatically when something in it changes. Nothing is rolled back automatically if an upgrade goes wrong: keep a second kernel
installed (kernels.md), and on btrfs or ZFS take a snapshot first (filesystems.md).
