# linux-lts

The LONG-TERM kernel: one of kernel.org's "longterm" series (6.18, the newest
one when this was written; the next one is moved to when it is out), with its
point releases. `linux` is the current stable kernel; the two install side by
side (their /boot files, module directories and build trees are named by
version). This is the kernel ZFS is built for (zfs-kmod-lts): OpenZFS 2.4
supports kernels up to 7.2, so not the current one. Files (the configuration)
and install scripts are copies of linux's. The configuration is the
live DKRescue ISO's own (boot/config-6.19-dkrescue, built from `defconfig` +
kvm_guest.config plus the options of the DKRescue posts), used as is:
`make olddefconfig` only fills in anything the config does not mention (for a
newer or older kernel than 6.19 that is the options that kernel added; options
it lacks are dropped).

Modules go to /usr/lib/modules; /lib is a link to /usr/lib on this system.
r2: install and upgrade scripts write systemd-boot entries (gen-systemd-boot),
when systemd-boot is installed. UDF is built in (=y), like exFAT and NTFS3, so the
live ISO's init can find an image on any stick Ventoy or a DVD uses.
r10: linux-devel, the build tree out-of-tree modules (ZFS) are built against:
/usr/src/linux-<release>, linked from /usr/lib/modules/<release>/build.
r4 (2026-11-20): btrfs and XFS built in (=y), as in linux r4: a single-disk btrfs or XFS root boots with no initramfs.
The kernel rebuild is left for the next world run. (The ZFS module is built against this kernel; ZFS stays a module.)
r2: the kernel's local version is -FenrirOS (was -dkrescue); files/config sets it and the /boot names follow it.
r3 (2026-12-02, the user): an upgrade keeps the kernel it replaces (rundeps kernel-keep; scripts/pre-upgrade, post-install and post-upgrade call it; the manifest
usr/lib/kernel-keep/linux-lts.manifest tells it which files are the kernel). The newest keeps its file names; docs/os/kernels.md.
r4 (2026-12-07, the user): an ext2 driver of 2026-12-06 was never built; the old ext2 driver is dropped again (it was for the user's uncle, who builds their own kernel); the ext4 driver mounts ext2 (CONFIG_EXT4_USE_FOR_EXT2=y), built in as before.
Also r4 (2026-12-07, the user): I2C_CHARDEV as a module, as in linux r8.
Also r4: the connection helpers that were off (end of hardware.config); firewalld failed without netbios-ns.

- 6.18.71 r2: 2027-01-02 (the user: a mail server's NVMe drive only worked with nvme_core.default_ps_max_latency_us=0 pcie_aspm=off pcie_port_pm=off): files/hardware.config no longer sets CONFIG_PCIEASPM_POWER_SUPERSAVE, so the ASPM policy is the kernel's default, which keeps what the firmware set up (as Arch, Debian and Fedora ship). POWER_SUPERSAVE turned on L1 and the L1 substates for every PCIe link, which some NVMe drives and bridges do not survive. The build checks that CONFIG_PCIEASPM_DEFAULT=y. Not built.
