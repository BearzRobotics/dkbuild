# linux-debug

The DEBUG kernel (2026-12-17, the user, for the uncle John): the same configuration as `linux` (files/config, hardware.config and general.config are copies of
linux's, merged the same way) with debugging turned on (files/debug.config, merged last): DWARF 5 debug information, lockdep and lock statistics, sleeping-in-atomic
and list/scatter-gather/notifier checks, VM debugging, SLUB debugging on, page poisoning, kmemleak, KFENCE, UBSAN bounds, object debugging, function-graph and stack tracing,
failure injection, KGDB/KDB and PM/ACPI debugging. It is SLOW (lockdep, SLUB_DEBUG_ON and DEBUG_VM cost a good part of the speed) and is for finding bugs, not for daily use.
Not in it: KASAN (it doubles the memory use; a build with it would be another package). The name ends in -FenrirOS-debug, so it installs next to `linux`:
/boot/vmlinuz-<series>-FenrirOS-debug, /usr/lib/modules/<release>-FenrirOS-debug. ZFS is not built for it. vmlinux with the debug information is in linux-debug-dbg.
KEEP IN STEP with linux: the same version and source; when linux's configuration files change, copy them here (cp ../linux/files/*.config ../linux/files/config files/).
The option list was checked by running `make LLVM=1 olddefconfig` on the 7.3.9 source (every option in debug.config survives; two that the kernel no longer has were dropped);
the BTF options could not be checked there (no pahole on that machine) and are the same as linux's. The build was not run.

- 7.4 r1: 2027-01-02 (the user: a mail server's NVMe drive only worked with nvme_core.default_ps_max_latency_us=0 pcie_aspm=off pcie_port_pm=off): files/hardware.config no longer sets CONFIG_PCIEASPM_POWER_SUPERSAVE, so the ASPM policy is the kernel's default, which keeps what the firmware set up (as Arch, Debian and Fedora ship). POWER_SUPERSAVE turned on L1 and the L1 substates for every PCIe link, which some NVMe drives and bridges do not survive. The build checks that CONFIG_PCIEASPM_DEFAULT=y. Not built.
