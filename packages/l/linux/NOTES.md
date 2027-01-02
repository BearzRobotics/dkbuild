# linux

needed by: every bootable image. The CURRENT kernel: the newest stable release
(kernel.org's "stable"), moved up when the next one is out. linux-lts is the
long-term series; the two install side by side (their /boot files, module
directories and build trees are named by version). ZFS is built for linux-lts
only (OpenZFS 2.4 supports kernels up to 7.2; see zfs). The configuration is the
live DKRescue ISO's own (boot/config-6.19-dkrescue, built from `defconfig` +
kvm_guest.config plus the options of the DKRescue posts), used as is:
`make olddefconfig` only fills in anything the config does not mention (for a
newer or older kernel than 6.19 that is the options that kernel added; options
it lacks are dropped).

Modules go to /usr/lib/modules; /lib is a link to /usr/lib on this system.
r2: install and upgrade scripts write systemd-boot entries (gen-systemd-boot),
when systemd-boot is installed. UDF is built in (=y), like exFAT and NTFS3, so the
live ISO's init can find an image on any stick Ventoy or a DVD uses.
r4 (2026-11-20): btrfs and XFS are built in (CONFIG_BTRFS_FS=y, CONFIG_XFS_FS=y; with XFS quota and POSIX ACL, and the options
btrfs pulls in, XOR_BLOCKS, RAID6_PQ and ZSTD_COMPRESS, set to =y so olddefconfig changes nothing), so a single-disk btrfs or XFS
root boots with no initramfs, like ext4 (docs/initramfs.md). Needs a kernel rebuild: left for the next world run.
r10: linux-devel, the build tree out-of-tree modules (ZFS) are built against:
/usr/src/linux-<release>, linked from /usr/lib/modules/<release>/build.
r2: the kernel's local version is -FenrirOS (was -dkrescue); files/config sets it and the /boot names follow it.
release 3 (2026-11-29, the user): RTC_HCTOSYS and LP_CONSOLE on, with PARPORT, PARPORT_PC and PRINTER built in; the
default CPU governor is schedutil (it was userspace); lockup and hung-task reports, pstore, ACPI APEI error reports,
dynamic debug; FORTIFY_SOURCE, hardened usercopy and slab free lists.
r6 (2026-12-02, the user): an upgrade keeps the kernel it replaces (rundeps kernel-keep; scripts/pre-upgrade, post-install and post-upgrade call it; the manifest
usr/lib/kernel-keep/linux.manifest tells it which files are the kernel). The newest keeps its file names; docs/os/kernels.md.
r7 (2026-12-06, the user's uncle): the old ext2 driver is built in (CONFIG_EXT2_FS=y, with xattr, POSIX ACL and security labels), like ext4, btrfs and XFS: an ext2 root boots with no
initramfs. The kernel marks it deprecated (no time stamps past 2038). Until now ext4 answered to ext2 mounts (EXT4_USE_FOR_EXT2); that option cannot be set with the real driver, so it is gone.

- 7.4 r1: 2027-01-02 (the user: a mail server's NVMe drive only worked with nvme_core.default_ps_max_latency_us=0 pcie_aspm=off pcie_port_pm=off): files/hardware.config no longer sets CONFIG_PCIEASPM_POWER_SUPERSAVE, so the ASPM policy is the kernel's default, which keeps what the firmware set up (as Arch, Debian and Fedora ship). POWER_SUPERSAVE turned on L1 and the L1 substates for every PCIe link, which some NVMe drives and bridges do not survive. The build checks that CONFIG_PCIEASPM_DEFAULT=y. Not built.
