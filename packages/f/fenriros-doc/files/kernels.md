# Kernels: installing a new one

## Building your own kernel

**Give it a name of its own.** Our config ends the release in `-FenrirOS`. A kernel you build with that ending, of a version we also ship, shares `/usr/lib/modules/<release>` with ours: a
package upgrade can overwrite your modules, and the pruning of old kernels can delete your image. Set `CONFIG_LOCALVERSION` to something else (below: `-mine`) and our upgrades leave your kernel,
its modules and its initramfs alone.

    apk add base-devel
    # in the unpacked kernel source, starting from the running distribution kernel's configuration
    cp /boot/config-7.3-FenrirOS .config
    scripts/config --set-str LOCALVERSION -mine --disable LOCALVERSION_AUTO
    make olddefconfig          # then `make menuconfig` for your own changes
    make -j"$(nproc)"
    rel=$(make -s kernelrelease)          # 7.3.6-mine
    # as root:
    make modules_install                  # /usr/lib/modules/$rel
    cp arch/x86/boot/bzImage /boot/vmlinuz-$rel
    cp System.map /boot/System.map-$rel
    cp .config /boot/config-$rel
    dkinitramfs --release "$rel"          # /boot/initrd.img-$rel; not needed for a plain root on built-in drivers
    dklilo config --add-missing           # a boot entry; with systemd-boot: gen-systemd-boot

Copy the files by hand as above and not with `make install`, so you know the names. Keep a distribution kernel installed and in the menu, to boot when yours does not.

Keep in the configuration: `DEVTMPFS` with `DEVTMPFS_MOUNT`, `BLK_DEV_INITRD`, `MAGIC_SYSRQ` (the recovery shell's `reboot`), the SELinux options if you use it, and your disk controller and root
file system (built in, if you boot without an initramfs). `BLK_DEV_RAM` (`/dev/ram0`; ours has it built in, `brd.rd_size=` in KiB sets the size) is for RAM disks.

What still touches your kernel:

- `depmod` runs for every installed kernel when a package adds modules. It only rewrites the index.
- With dklilo, the next upgrade of our kernel may add a menu entry for yours. `ADD_ENTRIES=no` in `/etc/kernel-keep.conf` stops that.
- With systemd-boot, every upgrade of our kernel **deletes and rewrites `loader/entries/fenriros-*.conf`**, for all kernels in `/boot`. Keep a hand-written entry under another file name.
- Out-of-tree modules (ZFS, for one) are built for our kernels only. A root on ZFS needs you to build them for yours.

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

The initramfs of a distribution kernel is remade by `dksysconf` when something it carries changes (updating.md). For a kernel you built, you make it: `dkinitramfs` with your release name (initramfs.md), and add a `dklilo` entry (`dklilo config --add-missing`).

## Checked

- 2026-12-02: the file names and the install steps above were read from the `linux` recipe and from `/boot` on a G3S installed from `dkde-devel-20261202-0749`
  (`vmlinuz-7.3-FenrirOS` for kernel 7.3.6). `dklilo.conf` and the manual page were read there too.
- Not checked: an upgrade within the series on a real system (kernel 7.3.6 r4 to r5 was only simulated), a new series next to an old one, `dklilo config` output on a
  machine with two kernels.
