# linux-libre

The LIBRE kernel (2026-12-23, the user): GNU linux-libre, the kernel with every binary blob removed (firmware names and the code that loads them, blob-only drivers'
parts), so that nothing non-free is loaded by it or can be. The configuration is linux's (files/config, hardware.config and general.config are copies of linux's, merged
the same way) plus files/libre.config, merged last; the merge was run on this source and on kernel.org's 7.3.9 with the same files, and the two .config files differ only in
CONFIG_LOCALVERSION. The libre tarball is kernel.org's source with the blobs deblobbed (its log, linux-libre-7.3.9-gnu.log, lists each removal); it is built the same way.
The price, which is the point: hardware that cannot start without firmware does not work with this kernel. That is most of AMD and NVIDIA graphics (amdgpu, nouveau),
most Wi-Fi and Bluetooth chips, many sound DSPs (Intel SOF), and CPU microcode updates. A machine with Intel graphics and free-firmware Wi-Fi (Atheros ath9k_htc, for one),
or a virtual machine, is what it is for. firmware-linux is not needed by it and is not a dependency.
The kernel's own name carries `-gnu` (EXTRAVERSION), so the release is 7.3.9-gnu-FenrirOS-libre, and the /boot files are named vmlinuz-7.3-FenrirOS-libre: it installs next to
`linux` and kernel-keep treats it as one more flavour (its manifest is linux-libre.manifest). The HDA softdep file has its own name (snd-hda-intel-libre.conf): linux owns snd-hda-intel.conf.
KEEP IN STEP with linux: the same version, as soon as GNU publishes that release (linux-libre.fsfla.org follows kernel.org by a few days); when linux's configuration files change, copy them here.
The tarball's signature (linux-libre-7.3.9-gnu.tar.xz.sign, key 474402C8C582DAFBE389C427BCB7CF877E7D47A7) was not checked: the key is not on this machine. The sha256 below is of the file as fetched.

- 7.3.9 r2: 2027-01-02 (the user: a mail server's NVMe drive only worked with nvme_core.default_ps_max_latency_us=0 pcie_aspm=off pcie_port_pm=off): files/hardware.config no longer sets CONFIG_PCIEASPM_POWER_SUPERSAVE, so the ASPM policy is the kernel's default, which keeps what the firmware set up (as Arch, Debian and Fedora ship). POWER_SUPERSAVE turned on L1 and the L1 substates for every PCIe link, which some NVMe drives and bridges do not survive. The build checks that CONFIG_PCIEASPM_DEFAULT=y. Not built.
