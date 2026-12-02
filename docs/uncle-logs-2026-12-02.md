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
