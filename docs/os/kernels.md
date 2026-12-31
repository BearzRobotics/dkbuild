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
    rel=$(make -s kernelrelease)          # 7.3.8-mine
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
- Out-of-tree modules (ZFS, for one) are built for one exact kernel version and release of ours, and our upgrades keep the pair together (filesystems.md). A root on ZFS needs you to build them for yours.

## What the `linux` package puts on the disk

- `/boot/vmlinuz-<series>-FenrirOS`, `/boot/System.map-<series>-FenrirOS` and `/boot/config-<series>-FenrirOS`, where `<series>` is the version without its last part:
  kernel 7.3.8 installs `vmlinuz-7.3-FenrirOS`. The modules go to `/usr/lib/modules/<full release>/` (here `7.3.8-FenrirOS`).
- **The file names show the series only (7.3), on purpose; the full version (7.3.8) is kept elsewhere.** It is what lets a patch update replace the file in
  place, so the boot entry never needs to change. To see exactly which kernel you have: `uname -r` (running: `7.3.8-FenrirOS`), `ls /usr/lib/modules`
  (installed: one directory per full release), `apk info linux` (the package version), or `file /boot/vmlinuz-7.3-FenrirOS` (the version string inside the image).
- So **a new release in the same series (7.3.8 to 7.3.7) replaces the same file**, and the boot entries that already name `vmlinuz-7.3-FenrirOS` start the new
  kernel with no configuration change. Nothing is kept of the old kernel's image, so there is no older kernel to fall back to unless another one is installed
  (`linux-lts` has its own series name and can sit beside it: today the `linux` package is 7.3 and `linux-lts` is 6.18).
- **A new series (7.4) installs `vmlinuz-7.4-FenrirOS` next to the old file.** Nothing adds a boot entry for it: the loader only starts what `/boot/dklilo.conf` lists.
- The package's install scripts only call `gen-systemd-boot` when it exists (systemd-boot installs). They do nothing for dklilo. The trigger rebuilds the module
  index (`depmod`) of every installed kernel when a package adds out-of-tree modules.

## An upgrade keeps the old kernel

An upgrade must not leave a machine with only a new kernel that may not boot. The rule: **at least two kernels stay.** With 7.3.7 installed, upgrading to 7.3.8 removes
nothing; upgrading to 7.3.9 after that removes 7.3.7 (the newest two stay, and the running kernel is never removed, even beyond the limit). The same rule for
`linux-lts`, counted on its own. `KEEP` in `/etc/kernel-keep.conf` raises the number (never below two).

How it works (`kernel-keep`, a shell script in the `kernel-keep` package; tests in `tests/kernel-keep.sh`):

- The newest kernel keeps its file names, `/boot/vmlinuz-<series>-FenrirOS` (the installer and the image builder find the kernel by them), so the boot entries do not change.
- Before apk replaces the package files, the `pre-upgrade` script hard-links the old kernel's files aside (no space is used); the `post-upgrade` script puts them back
  under the old kernel's release: `/boot/vmlinuz-7.3.7-FenrirOS`, `System.map-`, `config-`, and `/usr/lib/modules/7.3.7-FenrirOS`. The previous kernel is also
  `/boot/vmlinuz-7.3-FenrirOS.old`, the name for a "previous kernel" boot entry.
- A new series (7.3 to 7.4): the old series' file name is kept as a hard link to the newest kernel, so an entry that names it still boots (the newest).
- A rebuild of the same release (r4 to r5 of 7.3.8) replaces it: the modules directory is named by the release, so two builds cannot both stay.
- The retained kernels belong to no package (apk does not remove them; `kernel-keep prune linux` applies the limit, or delete them by hand). `kernel-keep list linux` shows them.
- The packages ship a manifest (`/usr/lib/kernel-keep/<package>.manifest`) naming their kernel files: an install script that asked apk would wait for apk's own lock.

**The boot menu:** after a kernel is installed, `kernel-keep` asks dklilo to add entries for the kernels the menu lacks (`dklilo config --add-missing`, which only
appends, and which also adds the previous kernel's `.old` entry with `optional`). The call is on by default; `ADD_ENTRIES=no` in `/etc/kernel-keep.conf` turns it off. It never stops an upgrade.

**The initramfs:** after a kernel is installed, `kernel-keep` also writes its initramfs with `dkinitramfs` (`/boot/initrd.img-<series>-FenrirOS`), keeps the retained kernels' images under their releases and links `initrd.img-<series>-FenrirOS.old` to the previous one.
`ADD_INITRAMFS=no` in `/etc/kernel-keep.conf` leaves that to you. `kernel-keep initramfs` remakes the images of the installed distribution kernels (`dksysconf` runs it when something an initramfs carries changes); kernels you built keep theirs.

## A fallback you can install today: linux-lts

`linux-lts` is a second kernel package (its own series, so its own `/boot` files, with ZFS built for it). A new `linux` that does not boot does not touch it. Install it
(`apk add linux-lts`) and add a boot entry for it to `/boot/dklilo.conf` (copy an `image =` block, change the path and the label). It costs a second kernel in `/boot`
and a rebuild of the modules; it is only as old as the LTS series is.

## The kernel for ZFS: linux-zfs

OpenZFS supports a kernel series some weeks after kernel.org releases it, and `linux` does not wait: it follows the newest
stable series for its security fixes. `linux-zfs` is the same kernel (the same configuration) on the newest series OpenZFS
supports, kept on that series' latest release; today `linux` is 7.4 and `linux-zfs` is 7.3, which kernel.org still
maintains. ZFS's modules (`zfs-kmod`) are built for it, and the `zfs` package depends on it, so a system with ZFS always has a
kernel its modules are for. Its files carry `-zfs` (`/boot/vmlinuz-7.3-FenrirOS-zfs`, `/usr/lib/modules/7.3.11-FenrirOS-zfs`),
so it sits beside `linux` and `linux-lts`.

The ISOs that offer a ZFS root (base, server, DKDE, rescue) carry both kernels and boot `linux-zfs`, so the live system can
make and import pools. The installer keeps the one the new system needs: with ZFS (a ZFS root, the `zfs` service, or a pool
on a disk it leaves alone) it boots `linux-zfs` and removes `linux`; without ZFS it boots `linux` and removes `zfs`, which
takes `linux-zfs` with it. Later, `apk add zfs` brings `linux-zfs` and its modules back; the boot entry for it is yours to
add (copy an `image =` block in `/boot/dklilo.conf`). When an OpenZFS release supports the series `linux` is on, `linux-zfs`
moves up to it.

## Two more kernels: debug and gaming

Both are the same configuration as `linux` with options added, and both install **next to** `linux` (their names end in `-FenrirOS-debug` and `-FenrirOS-gaming`), so one is a menu entry away from the other.
Neither is installed or chosen for you. **Status (2026-12-18): both packages are built and in the repository, but I have not booted either one yet.**

`linux-debug` is for finding bugs: lockdep (deadlock and lock-order checks), DWARF 5 debug information, slab and page debugging, kmemleak, KFENCE, bounds checking (UBSAN), object debugging, function-graph
and stack tracing, failure injection and the kernel debugger (KGDB/KDB), with every SysRq function on. It is **slow**: use it to reproduce a problem and send the report, not every day.
`linux-debug-dbg` holds `vmlinux` with its debug information, for `gdb` and `crash`. KASAN is not in it (it doubles the memory use).

```sh
sudo apk add linux-debug          # then pick it in the boot menu
```

`linux-gaming` is for games, and for games with **Easy Anti-Cheat Linux v2** such as Fortnite's Linux beta. Epic asks the system for a signed kernel and signed modules, Secure Boot, measured boot
(a TPM 2.0), an active IOMMU, kernel lockdown in integrity mode, kexec off and the BPF security module (Epic's list as reported by the press; read Epic's own page before relying on it). The kernel
package covers the kernel's part: lockdown in integrity mode from the start, no kexec, only signed modules, `bpf` in the security modules, strict IOMMU. It also has `ntsync` for Wine and Proton,
BBR, and the Xbox, PlayStation, Nintendo and Steam controller drivers.

What it cannot do for you is **Secure Boot itself**: the firmware has to trust the key your kernel is signed with, and FenrirOS ships no signed boot loader yet (see [Boot loaders](boot-loader.md)).
Until that exists you sign the kernel and enroll your key yourself, and the game may still refuse to start; a game launching is up to the game. The price of the lockdown is real, which is why this is a separate kernel:
modules built outside the kernel's own build do not load (**no NVIDIA proprietary driver, no ZFS, no VirtualBox**), and there is no hibernation, no kexec and no raw memory or MSR writes. AMD and Intel graphics
with Mesa work as on the normal kernel.

## A kernel with no binary blobs: linux-libre

`linux-libre` is [GNU linux-libre](https://www.fsfla.org/ikiwiki/selibre/linux-libre/): the same kernel as `linux` (the same version and the same configuration) built from the source with every binary blob removed, the firmware names and the code
that loads them included. It installs **next to** `linux` (its name ends in `-FenrirOS-libre`, and the release in `-gnu-FenrirOS-libre`), and nothing chooses it for you. **Status (2026-12-23): the recipe is written and not built, and I have not booted it.**

```sh
sudo apk add linux-libre          # then pick it in the boot menu
```

The point is that nothing non-free is loaded by it or can be. The price is that hardware which cannot start without firmware **does not work**: most AMD and NVIDIA graphics, most Wi-Fi and Bluetooth chips, many sound DSPs, and CPU microcode updates.
A machine with Intel graphics and a Wi-Fi chip that needs no firmware (an Atheros one such as ath9k_htc, for one), or a virtual machine, is what it is for. It does not need the `firmware-linux` packages. If your screen stays black after choosing it,
pick the other kernel in the menu. GNU publishes each release a few days after kernel.org does, so this kernel can trail `linux` by that long.

## dklilo and a new kernel

- The loader reads `/boot/dklilo.conf` at every boot. **Changing the configuration, or adding and removing kernels, needs no loader reinstall** (dklilo's manual page).
- `dklilo config --add-missing` appends entries for kernels the menu lacks and leaves the rest as it is. See boot-loader.md.

The initramfs of a distribution kernel is remade by `dksysconf` when something it carries changes (updating.md). For a kernel you built, you make it: `dkinitramfs` with your release name (initramfs.md), and add a `dklilo` entry (`dklilo config --add-missing`).

