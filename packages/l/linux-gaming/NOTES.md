# linux-gaming

The GAMING kernel (2026-12-17, the user): linux's configuration (files/config, hardware.config and general.config are copies of linux's, merged the same way) plus
files/gaming.config, merged last. Two purposes: (1) Fortnite's Linux beta (2 December 2026) and other games that use Easy Anti-Cheat Linux v2, which asks the system for
a signed kernel and signed modules, Secure Boot, measured boot (TPM 2.0), an active IOMMU, kernel lockdown in integrity mode, kexec disabled and the BPF security module
(Epic's requirements as reported by PC Gamer, GamingOnLinux and others; Epic's own page was not read: check it before relying on this); (2) games in general: ntsync
for Wine and Proton, BBR with fq, and the controller drivers (Xbox, PlayStation, Nintendo, Steam).
What this package does NOT do, and cannot: Secure Boot itself. The firmware must trust the key the kernel image is signed with: sign vmlinuz with your own key (sbsigntools or sbctl,
both packaged) and enroll it, and use a loader that is signed too; FenrirOS ships no signed loader yet (docs/os/boot-loader.md). Measured boot is the loader's and the firmware's
part. Check the machine with Epic's own tooling for the distribution it supports.
The price of lockdown (integrity) and forced module signatures, which is why this is a separate kernel: modules that are not built in this build do not load (the signing key is
thrown away after the build): no NVIDIA proprietary driver, no ZFS, no VirtualBox/out-of-tree modules; no hibernation to disk, no /dev/mem or MSR writes, no kexec, no unsigned
firmware tricks. AMD and Intel GPUs (Mesa) and everything in linux's configuration work as before.
The name ends in -FenrirOS-gaming: it installs next to `linux`. KEEP IN STEP with linux: the same version and source; when linux's configuration files change, copy them here.
gaming.config was checked by running `make LLVM=1 olddefconfig` on the 7.3.9 source (with a stand-in pahole so that BTF could be selected): every option survives. The build was not run.

- 7.4 r1: 2027-01-02 (the user: a mail server's NVMe drive only worked with nvme_core.default_ps_max_latency_us=0 pcie_aspm=off pcie_port_pm=off): files/hardware.config no longer sets CONFIG_PCIEASPM_POWER_SUPERSAVE, so the ASPM policy is the kernel's default, which keeps what the firmware set up (as Arch, Debian and Fedora ship). POWER_SUPERSAVE turned on L1 and the L1 substates for every PCIe link, which some NVMe drives and bridges do not survive. The build checks that CONFIG_PCIEASPM_DEFAULT=y. Not built.
