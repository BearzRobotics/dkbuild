# Bug hunt on the spare machine: console too large, editor, console switching (2026-12-01)

Machine: GMKtec NucBox G3S, Intel N95 (Alder Lake-N), 8 GB, 256 GB SSD, a Sony TV on HDMI-A-1, UEFI, booted through dklilo.
System: the `dkde-devel` ISO, build 20261201-1058 (`iso-dkde-devel-20261201-1058`), installed to disk, kernel 7.3.6-FenrirOS.
All data files are in `docs/bug-data/2026-12-01-gmktec-g3s/` (named below). Everything was read through ssh as root; what was changed
on the machine is listed at the end.

## Summary

| # | What you saw | Verdict | Likely owner | Data |
|---|---|---|---|---|
| 1 | The text console is larger than the screen; the installer shows only a corner | **Cause found, proved on the hardware.** The console framebuffer is 1920x1080, the display is scanning out 1360x768 and shows only its top-left corner | kernel DRM/i915 fbdev, with the firmware's handoff mode behind it; possibly the boot loader | 01, 02, 03 |
| 2 | `edit` does not render right at the tty (unusable) | **Same cause as 1.** `edit` draws correctly on the whole 240x67 console; its status bar (row 67) and everything right of column 170 are off the visible area | follows from 1 | below |
| 3 | I can switch to a tty, not back, nor to another tty | **Not reproduced.** Switching by ioctl and by injected Alt+Fn and Ctrl+Alt+Fn keys works in every direction; the desktop comes back. A recorder for your real keyboard is running and needs one test from you | open | 04, 05, 08 |
| 4 | (seen on the way) `dkinstall-auto` is enabled on the installed system and never starts, so `boot` never completes | **Bug** | dkinstaller (installed system keeps a live-only service) and the image files | 07 |
| 5 | (seen on the way) greeter warning "Unable to acquire session bus" | minor bug | dkde (dkde-greeter) | 08 |
| 6 | (seen on the way) no HDMI sound; only the USB sound card exists | **Packaging gap**: the kernel loads the Sound Open Firmware (SOF) modules, the firmware is not on the system | our packages (firmware) | 06 |
| 7 | The tty was slow | measured: a displayed console scrolls 57x slower than a hidden one | follows from 1 in part | 09 |

## 1. The console is larger than the screen

What the hardware is doing, from `i915_display_info` and the DRM state (file 02):

- connector HDMI-A-1 lists its modes with 1360x768 first (the TV's preferred mode, from its first detailed timing: Sony, 1600 x 900 mm,
  1360x768 at 60.015 Hz, 85.5 MHz; file 03). 1920x1080 is also offered, from the TV's CEA video codes.
- the display pipe scans out **1360x768** (`pipe src=1360x768+0+0`), and its scalers are unused.
- the primary plane shows the framebuffer made by fbcon, **1920x1080**, with `src=1360x768+0+0`: the top-left 1360x768 of it. Nothing is scaled.
- the console is 240 columns by 67 rows (1920/8, 1080/16). On this TV about 170 columns by 48 rows (1360/8, 768/16) are visible, so the
  right 70 columns and the bottom 19 rows are off the screen.

How it got there (file 01): at 0.43 s the kernel takes the firmware's framebuffer (`simpledrm`, console 240x67, which is a
1920x1080 framebuffer: the firmware is an AMI UEFI). At 1.38 s i915 takes over and the console stays 240x67. The display state above was
read with tty1 active (so fbcon's own mode setting, not the compositor's): it shows 1360x768. I did not capture the very first frames of
the boot, so that the same mismatch exists from the start is inferred from what you saw in the installer. The desktop compositor asks the
connector itself and correctly uses 1360x768.

Not known: whether dklilo changes the firmware's graphics mode (the kernel's EFI stub uses whatever mode is current when it starts), so
the 1920x1080 may be the firmware's own default. This is the question for dklilo's owner.

Ideas, none tested yet (a test needs a reboot):

- a test kernel command line: `video=HDMI-A-1:1360x768`, expected to give a 170x48 console that fits. A one-off boot entry in
  `/boot/dklilo.conf` would test it without changing the default.
- dklilo choosing the graphics mode that matches the display's preferred (native) mode, if the firmware offers it.
- the installer drawing inside a small area anchored at the top-left (for example no larger than 100x40) so it is usable whatever the
  visible part is. A text program cannot tell that the screen is cropped.

## 2. `edit` at the tty

`edit` is `msedit` 2.0.0 (git 20261102). I ran it on the unused console tty2 with `TERM=linux` and read the console's text buffer
through `/dev/vcsu2` (the kernel's own console emulation). It draws a correct editor: the menu `File Edit View Help` on row 1, the text
area with its left margin (`│`), and the status bar `[Plain Text] [LF] [UTF-8] [Spaces:4] 1:1` on **row 67**. With 48 visible rows,
rows 49 to 67 are not on the screen, so the status bar and the lower part of the window are missing, and the right 70 columns of every
row too. That matches "doesn't render right". Colours were not compared. The same program in `dkde-term` is right because the terminal
there matches its window.

## 3. Switching between consoles

Tested:

- `VT_ACTIVATE` through ssh: tty1 to tty2 and back, tty1 to tty3 and back, tty1 to tty7: every one took about 0.05 s.
- the compositor came back by itself on tty7 (log: `Enabling seat`, `DRM FD resumed`, `Requesting modeset`), and the panel kept running.
- key presses through a virtual keyboard (uinput), which uses the same keymap path as a real one: Alt+F2, Alt+F3, Alt+F1,
  Ctrl+Alt+F2 and Alt+F7 all switched, from tty1, tty2 and tty3. Alt+F1 on tty7 did nothing, as designed: the compositor's console has the
  kernel keyboard off (`kbmode=OFF`, `KD=graphics`; file 04), so only the compositor's own Ctrl+Alt+Fn keys act there.
- the keymap has Alt+Fn and Ctrl+Alt+Fn for every console (file 05). One thing to know: **Right Alt is AltGr** in this keymap, so Right Alt+F1
  to F10 asks for consoles 13 to 22, which are empty and look like a dead screen. Which Alt did you press?

So the kernel and the compositor switch correctly here. A recorder (`/tmp/rec.py`, output `/tmp/keyrec.txt`) is logging the raw key
presses of your real keyboard and the active console. With it running, on tty1: press Alt+F2, then Alt+F1, then Ctrl+Alt+F7, and say so; the
log then shows whether the keys reached the kernel and what it did with them.

Seen at every switch, not a failure of the switch: the compositor logs `[ERROR] drm.c:1386 connector HDMI-A-1: Failed to disable CRTC 152`
when it gives up the seat (file 08). It is a message from the compositor's DRM backend, noted for whoever owns dkde-compositor.

## 4. `dkinstall-auto` on the installed system (dkinstaller / images)

`dinitctl list` on the installed system shows `dkinstall-auto (waiting for console)` and the `boot` service never reaching started. The
live images list `dkinstall-auto` under `services` (`images/dkde-devel.toml`, `dkde-devel-cli.toml`, `dkde.toml`, `rescue.toml`), which
makes `/etc/dinit.d/boot.d/dkinstall-auto`. The installer copies the live system, and nothing in dkinstaller's source removes the link.
The service has `options: starts-on-console` and `loginready` already holds the console, so it never starts. Harmless in effect (without
`dkinstall.auto=1` it would exit at once), but `boot` never completes. File 07 has the unit, its owner package and the service list.
A live boot probably does the same; not checked.

## 5. dkde-greeter

`Gtk-WARNING: Unable to acquire session bus: Cannot autolaunch D-Bus without X11 $DISPLAY` at 22:55:18, then the window maps fine
(file 08). The greeter runs without a session bus.

## 6. Sound

Only the USB card is present (`/proc/asound/cards`). `snd_hda_intel` says `Cannot probe codecs, giving up`; the SOF modules
(`snd_sof`, `snd_sof_pci_intel_tgl`) are loaded, but `/lib/firmware/intel/sof*` does not exist. The kernel has `CONFIG_SND_SOC_SOF_ALDERLAKE=m`.
So the likeliest cause is the missing Sound Open Firmware package (firmware and topology files). Not tested: adding it. File 06.

## 7. Console speed

File 09: 20,000 lines of 90 characters took 0.07 s on a console that is not displayed and 3.82 s on the displayed one (5,232 lines/s),
at 2.1 GHz with the `powersave` governor, a 1920x1080 32-bit framebuffer and no fbcon acceleration. Part of the cost is the large console
that the screen cannot even show; compare after fixing 1.

## Other things seen (information only)

- the firmware boot list still has stale AlmaLinux and Windows entries; dklilo is first.
- the installed root partition is labelled `dkrescue`, the 512 MB boot partition `ESP`.
- BIOS ACPI errors for `TXHC.RHUB.SS01` and `SS02`; one USB device (`usbhid 1-6:1.3`) without an input interrupt endpoint.
- Wi-Fi (rtw88_8821ce) connected by itself; there is no wired link.

## What I changed on the machine

- loaded the kernel module `uinput` for the key test (still loaded unless removed after the recorder test).
- mounted `debugfs` three times to read display state, and unmounted it again each time.
- switched consoles (several times), ending on tty1; ran `edit /etc/hostname` on tty2 and killed it (tty2 shows a login prompt again).
- left files `/tmp/rec.py`, `/tmp/keyrec.txt`, `/tmp/vcs.py` and the recorder process (stops by itself after 15 minutes).
- the dkde session was left running on tty7. Nothing under `/etc`, `/boot` or the package database was touched.
