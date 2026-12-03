# The uncle's logs (read 2026-12-02, copies in /home/dakota/dklogs: /etc, /root, /home/live)

Machine: Gigabyte B650M AORUS ELITE AX (BIOS F1 09/05/2022), AMD Ryzen 7 7700X, an AMD graphics card with VCE/UVD firmware (amdgpu 0000:01:00.0), USB mouse.
Booted: dkde-devel-20261201-1058 live (via GRUB). Result (his note): "boots straight to a desktop with no problem".

## What the logs show
- **The hard-drive install that fails in dinit is from a much older image, not from the 2026-11-30/12-01 rebuild.** Its /etc/dinit.d has boot.000/boot.001 and
  early-filesystems.000-002 leftovers, `type = process` for udev-settle and udev-trigger, `udevd --daemon -D`, an early-filesystems.sh without the
  rescue_proc and mount-once logic, and only modules, syslogd, tty1 and the udev services in boot.d (no dbus, elogind, greetd, NetworkManager, firewalld).
  The live image he compared against has all of that fixed (scripted udev services, udevd --ready-notify, the new early-filesystems.sh).
  So no new bug: install again from the new ISO and see whether the installed system boots (the install test passes on both new ISOs).
- **"Speculative Return Stack Overflow: IBPB-extending microcode not applied!"** on the 20261201-1058 live image: no AMD microcode was loaded.
  The new ISOs (20261202-0749, -0812) carry /boot/microcode.img (cpu-microcode: Intel and AMD) and dklilo passes it as an initrd: check
  `dmesg | grep -i -e microcode -e "Return Stack"` on this machine after the next boot.
- Firmware bugs of the board (not ours): ACPI _PRW AE_ALREADY_EXISTS, "ACPI status differs from reality", BIOS _OSI, ccp psp "broken BIOS".
- `snd_hda_intel 0000:01:00.1: Cannot probe codecs, giving up`: the graphics card's HDMI audio function; the card's own HDMI audio will not work
  (the motherboard audio is unaffected). To look at on that machine: it may need `snd_hda_intel.probe_mask` or a newer card firmware.
- amdgpu: "Failed to populate edc leakage registers!" and "Failed to setup vendor infoframe on connector HDMI-A-1: -22": warnings, display works.
- dkde session: PipeWire was not running (pa_context_connect refused; RTKit ServiceUnknown, no rtkit service): the compositor autostart fix
  (dkde-compositor r2) is in the new ISOs. GTK "gtk-interface-color-scheme" warnings are dkde's (already in requests).
  dkde-idle, panel and terminal log the loss of the compositor at 00:06:18 (the end of the session; nothing before it points to a crash).

## The installed system does not boot (reported 2026-12-02; findings relayed by the user, not logs we have)

Machine: Gigabyte B650M AORUS ELITE AX, BIOS F1 09/05/2022 (the first BIOS for the board), Ryzen 7 7700X, an AMD graphics card. Every ISO so far: the live system works, the installed system does not.
Reported so far, from the installed boot, in the user's words and the order they came:
- It fails to boot; no login on any console, and no way in over the network.
- "Udev exceeded allowed stop time", later "sysctl exceeded allowed start time" (dinit's 10 s stop and 60 s start timeouts).
- "His udev log says no device nodes."
- "Missing firmware for dmi?" (a question; DMI is the BIOS table, not a firmware file; which device or file was named is not known).
- "Lots of ACPI failure" (the old ISO's live boot on this machine had 1 ACPI Error, 1 ACPI BIOS Error, 1 Warning and 9 "Firmware Bug" lines; so this is more than before).

Read: the kernel is not setting up this machine's devices on the installed boot, and the timeouts follow from that. Not explained: why the live system is fine. Our installed systems boot in QEMU and on a GMKtec G3S.
Asked of the uncle, cheapest first: (1) update the BIOS; (2) boot the installed entry with `init=/bin/sh` and run `dmesg | grep -ciE acpi` and `ls /dev | head`, mount proc and sys and check `mount | grep -E " / | /dev | /sys | /proc "`; (3) the same ACPI count from the new live ISO; (4) a photo of the failing screen and `/lnx/var/log/messages` and `kern.log` from a failed boot;
(5) optional: start `udevd --debug` by hand in that shell (the block in the conversation of 2026-12-02) and run `udevadm settle --timeout=60`. Nothing is changed in any package for this until the cause is known. The initramfs (docs/os/initramfs.md) will give a shell with the reason when a root cannot be mounted, which this machine would also have helped with.
