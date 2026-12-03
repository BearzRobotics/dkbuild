# Kernels: installing a new one

## What the `linux` package puts on the disk

- `/boot/vmlinuz-<series>-FenrirOS`, `/boot/System.map-<series>-FenrirOS` and `/boot/config-<series>-FenrirOS`, where `<series>` is the version without its last part:
  kernel 7.3.6 installs `vmlinuz-7.3-FenrirOS`. The modules go to `/usr/lib/modules/<full release>/` (here `7.3.6-FenrirOS`).
- So **a new release in the same series (7.3.6 to 7.3.7) replaces the same file**, and the boot entries that already name `vmlinuz-7.3-FenrirOS` start the new
  kernel with no configuration change. Nothing is kept of the old kernel's image, so there is no older kernel to fall back to unless another one is installed
  (`linux-lts` has its own series name and can sit beside it).
- **A new series (7.4) installs `vmlinuz-7.4-FenrirOS` next to the old file.** Nothing adds a boot entry for it: the loader only starts what `/boot/dklilo.conf` lists.
- The package's install scripts only call `gen-systemd-boot` when it exists (systemd-boot installs). They do nothing for dklilo. The trigger rebuilds the module
  index (`depmod`) of every installed kernel when a package adds out-of-tree modules.

## An upgrade keeps the old kernel (decided and written 2026-12-02, the user; not built into a package yet)

An upgrade must not leave a machine with only a new kernel that may not boot. The rule: **at least two kernels stay.** With 7.3.7 installed, upgrading to 7.3.8 removes
nothing; upgrading to 7.3.9 after that removes 7.3.7 (the newest two stay, and the running kernel is never removed, even beyond the limit). The same rule for
`linux-lts`, counted on its own. `KEEP` in `/etc/kernel-keep.conf` raises the number (never below two).

How it works (`kernel-keep`, a shell script in the `kernel-keep` package; tests in `tests/kernel-keep.sh`):

- The newest kernel keeps its file names, `/boot/vmlinuz-<series>-FenrirOS` (the installer and the image builder find the kernel by them), so the boot entries do not change.
- Before apk replaces the package files, the `pre-upgrade` script hard-links the old kernel's files aside (no space is used); the `post-upgrade` script puts them back
  under the old kernel's release: `/boot/vmlinuz-7.3.7-FenrirOS`, `System.map-`, `config-`, and `/usr/lib/modules/7.3.7-FenrirOS`. The previous kernel is also
  `/boot/vmlinuz-7.3-FenrirOS.old`, the name for a "previous kernel" boot entry.
- A new series (7.3 to 7.4): the old series' file name is kept as a hard link to the newest kernel, so an entry that names it still boots (the newest).
- A rebuild of the same release (r4 to r5 of 7.3.6) replaces it: the modules directory is named by the release, so two builds cannot both stay.
- The retained kernels belong to no package (apk does not remove them; `kernel-keep prune linux` applies the limit, or delete them by hand). `kernel-keep list linux` shows them.
- The packages ship a manifest (`/usr/lib/kernel-keep/<package>.manifest`) naming their kernel files: an install script that asked apk would wait for apk's own lock.

**The boot menu:** after a kernel is installed, `kernel-keep` asks dklilo to add entries for the kernels the menu lacks (`dklilo config --add-missing`, which only
appends, and which also adds the previous kernel's `.old` entry with `optional`). **dklilo has that command from 0.0.7-rc.3** (the specification we sent is in
`docs/requests-2026-12-01-dkinstaller-dklilo.md`; upstream's manual page `dklilo(1)` describes what it does); with an older dklilo nothing is added, and you add an entry by hand (`image = /boot/vmlinuz-7.3-FenrirOS.old`). The call is on by
default (the user's decision, 2026-12-02); `ADD_ENTRIES=no` in `/etc/kernel-keep.conf` turns it off. It never stops an upgrade.

## A fallback you can install today: linux-lts

`linux-lts` is a second kernel package (its own series, so its own `/boot` files, with ZFS built for it). A new `linux` that does not boot does not touch it. Install it
(`apk add linux-lts`) and add a boot entry for it to `/boot/dklilo.conf` (copy an `image =` block, change the path and the label). It costs a second kernel in `/boot`
and a rebuild of the modules; it is only as old as the LTS series is.

## dklilo and a new kernel

- The loader reads `/boot/dklilo.conf` at every boot. **Changing the configuration, or adding and removing kernels, needs no loader reinstall** (dklilo's manual page).
- dklilo has no command that adds a kernel to an existing configuration. `dklilo config` writes a first `dklilo.conf` by scanning a directory (`--boot DIR`) for
  `vmlinuz*`, newest first, each with its initramfs and the CPU microcode images (`-o FILE` to write somewhere else, `--force` to overwrite); it does not merge
  into a file you have edited.
- Adding the new series by hand: copy an `image =` block of `/boot/dklilo.conf`, change the `image =` path and the `label`, then run `dklilo check` (it currently
  stops on an installed system, see boot-loader.md) or boot and look at the menu. To see what a scan would list: `dklilo config --boot /boot -o /tmp/new.conf`
  and compare it with the file in use.
- Asked of dklilo (docs/requests-2026-12-01-dkinstaller-dklilo.md): a command that adds the kernels missing from the configuration and leaves the rest as it is.

## Checked

- 2026-12-02: the file names and the install steps above were read from the `linux` recipe and from `/boot` on a G3S installed from `dkde-devel-20261202-0749`
  (`vmlinuz-7.3-FenrirOS` for kernel 7.3.6). `dklilo.conf` and the manual page were read there too.
- Not checked: an upgrade within the series on a real system (kernel 7.3.6 r4 to r5 was only simulated), a new series next to an old one, `dklilo config` output on a
  machine with two kernels.
