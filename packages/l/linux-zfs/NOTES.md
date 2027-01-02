# linux-zfs

The Linux kernel on the newest series OpenZFS supports, for systems with ZFS (docs/os/kernels.md, "The kernel for ZFS").
`linux` follows the newest stable series for its security fixes and does not wait for OpenZFS; zfs-kmod is built against
this kernel instead, and `zfs` depends on it.

It is linux's recipe with four differences, kept so by hand when linux changes (its files/ and scripts/ are copies of
linux's):
- the version: the latest release of the newest series OpenZFS supports (META's Linux-Maximum in the zfs source; the
  OpenZFS release notes say "compatible with 4.18 - N kernels"), while kernel.org maintains that series;
- CONFIG_LOCALVERSION gets `-zfs` (setup, after copying the config), so /boot/vmlinuz-7.3-FenrirOS-zfs, the module
  directory 7.3.11-FenrirOS-zfs and the build tree never share a name with linux's;
- the modprobe file is snd-hda-intel-zfs.conf and the kernel-keep manifest linux-zfs.manifest (scripts/ call
  `kernel-keep ... linux-zfs`), so both kernels can be installed;
- the -devel subpackage depends on linux-zfs.

When an OpenZFS release supports linux's series, this moves up to it (and to linux's version, if that is still the
newest of the series).

- 2026-12-31 (the user: "too many vulnerabilities to hold the kernel back. If anything we can have a linux-zfs that
  builds a kernel compatible with the linux kernel and then make the zfs package depend on it"): new, 7.3.11 (kernel.org's
  stable series; linux went to 7.4, which OpenZFS 2.4.5 does not support). Checksum from kernel.org's sha256sums.asc. The
  ISOs with zfs list linux-zfs in place of linux. Not built.

- 7.3.11 r2: 2027-01-02 (the user: a mail server's NVMe drive only worked with nvme_core.default_ps_max_latency_us=0 pcie_aspm=off pcie_port_pm=off): files/hardware.config no longer sets CONFIG_PCIEASPM_POWER_SUPERSAVE, so the ASPM policy is the kernel's default, which keeps what the firmware set up (as Arch, Debian and Fedora ship). POWER_SUPERSAVE turned on L1 and the L1 substates for every PCIe link, which some NVMe drives and bridges do not survive. The build checks that CONFIG_PCIEASPM_DEFAULT=y. Not built.
