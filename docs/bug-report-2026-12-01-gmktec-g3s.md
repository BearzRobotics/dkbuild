# Bug hunt on the spare machine (2026-12-01)

Machine: GMKtec NucBox G3S, Intel N95 (Alder Lake-N), 8 GB, 256 GB SSD, a Sony TV on HDMI-A-1, UEFI, booted through dklilo.
System: the `dkde-devel` ISO, build 20261201-1058 (`iso-dkde-devel-20261201-1058`), installed to disk, kernel 7.3.6-FenrirOS.
All data files are in `docs/bug-data/2026-12-01-gmktec-g3s/` (numbers below). Everything was read through ssh as root. What was changed
on the machine is listed at the end. Fixes marked "written" are in the repository but **not built or tested yet**: the build lock of the
tree is held by the running `gcc` rebuild.

## Summary

| # | Symptom | Verdict | Owner | Data |
|---|---|---|---|---|
| 1 | The text console is larger than the screen; the installer shows only a corner | **Proved.** Console framebuffer 1920x1080, display scanning out 1360x768, the top-left part shown | kernel DRM/i915 fbdev with the firmware's handoff mode; maybe dklilo | 01, 02, 03 |
| 2 | `edit` does not render right at the tty | **Two causes.** (a) The console is bigger than the screen, so the status bar (row 67) is off the visible 48 rows (fixed by `video=HDMI-A-1:1920x1080`; you confirmed it fits and is usable). (b) The menu bar has no colour: `edit` uses 24-bit colour, the Linux console turns its dark blue and grey backgrounds into black. **Ubuntu's `edit` looks the same at a tty (the user checked), so (b) is not a FenrirOS bug** | (a) as 1; (b) none: how the editor and the Linux console behave | 22, below |
| 3 | I can switch to a tty but not back or to another | **Cause found.** On the console **Right Alt is AltGr**, so Right Ctrl + Right Alt + Fn is bound to nothing. The compositor accepts either Alt. Left Alt works (recorded). A fix is verified on the running machine | our console keymap setup; dkinstaller writes the `keymap` service | 04, 05, 10, 11, 16 |
| 4 | The issue file never printed on the live ISO | **Cause found.** util-linux 2.42 `agetty` reads the default issue files only if the build has `scandirat`, which musl lacks. Fix written | our `util-linux` recipe (upstream behaviour on musl) | 12, 13 |
| 5 | `dkinstall-auto` stays enabled on the installed system and never starts, so `boot` never completes | **Bug** | dkinstaller and the image files | 07 |
| 6 | greeter warning "Unable to acquire session bus" | minor bug | dkde (dkde-greeter) | 08 |
| 7 | No HDMI sound; only the USB sound card exists | **Packaging gap**: SOF firmware missing. Recipe written | our packages | 06 |
| 8 | `old_microcode: Vulnerable` | **Packaging gap and boot-entry gap**: no Intel microcode on the system, and the installed boot entries have no initrd. Recipe written | our packages; dkinstaller and dklilo for the `initrd` line | 14, 15 |
| 9 | The tty was slow | measured: a displayed console scrolls 57x slower than a hidden one | follows from 1 in part | 09 |

## 1. The console is larger than the screen

From `i915_display_info` and the DRM state (file 02):

- connector HDMI-A-1 lists 1360x768 first (the Sony TV's preferred mode: its first detailed timing is 1360x768 at 60.015 Hz, 85.5 MHz;
  file 03). 1920x1080 is also offered, from the TV's CEA video codes.
- the display pipe scans out **1360x768** (`pipe src=1360x768+0+0`); its scalers are unused.
- the primary plane shows the framebuffer made by fbcon, **1920x1080**, with `src=1360x768+0+0`: the top-left 1360x768 of it. Nothing is scaled.
- the console is 240 columns by 67 rows (1920/8, 1080/16). On this TV about 170 columns by 48 rows (1360/8, 768/16) are visible: the
  right 70 columns and the bottom 19 rows are off the screen.

File 01: at 0.43 s the kernel takes the firmware's framebuffer (`simpledrm`, console 240x67, i.e. 1920x1080; the firmware is an AMI UEFI).
At 1.38 s i915 takes over and the console stays 240x67. The display state above was read with tty1 active (fbcon's own mode setting, not
the compositor's). I did not capture the very first frames of the boot, so that the same mismatch exists from the start is inferred from
what you saw in the installer. The compositor asks the connector itself and uses 1360x768, correctly.

Not known: whether dklilo changes the firmware's graphics mode (the kernel's EFI stub uses whatever mode is current when it starts), so
the 1920x1080 may be the firmware's own default. A question for dklilo's owner.

Tests on the machine, one reboot each, the entry added to `/boot/dklilo.conf` (files 18, 20, 21; the display state was read with tty1 active):

| kernel parameters | console | display mode | what the plane shows | result |
|---|---|---|---|---|
| none (as installed) | 240x67, 1920x1080 framebuffer | 1360x768 | top-left 1360x768 of the framebuffer | cropped, as you saw |
| `video=HDMI-A-1:1360x768` | the same | 1360x768 | the same | **no change** |
| `video=HDMI-A-1:1360x768 i915.fastboot=0` | the same | 1360x768 | the same | **no change** |
| `video=HDMI-A-1:1920x1080` | the same 240x67 | **1920x1080** (at 50 Hz) | the whole 1920x1080 framebuffer, no crop | the whole console is on the display, scaled by the TV; **to be confirmed by eye** |

So the framebuffer size comes from the firmware's handoff (1920x1080) and the driver keeps it whatever mode is asked for; asking for a smaller
mode only crops. The parameter that works is the one that makes the display mode match the framebuffer. It gives a console that fits but
is scaled by the TV (text a little soft). The first 1920x1080 mode the connector lists is the 50 Hz one; `video=HDMI-A-1:1920x1080@60` would ask
for 60 Hz (not tested). A real fix is for the kernel or the boot loader to make the console framebuffer match the display's native mode
(dklilo choosing the graphics mode, if the firmware offers 1360x768; or a kernel change). A boot parameter cannot be written into every
system, because it depends on the screen. A text program, such as the installer, cannot tell that the screen is cropped; one idea is to draw
in a small area anchored at the top-left, so it is usable whatever part is visible.

Not known: whether dklilo changes the firmware's graphics mode (the kernel's EFI stub uses whatever mode is current when it starts), so
the 1920x1080 may be the firmware's own default. A question for dklilo's owner.

## 2. `edit` at the tty

`edit` is `msedit` 2.0.0 (git 20261102). Run on the unused console tty2 with `TERM=linux`, with the console's text buffer read through
`/dev/vcsu2` (the kernel's own console emulation): a correct editor, menu `File Edit View Help` on row 1, the text area with its `│`
margin, and the status bar `[Plain Text] [LF] [UTF-8] [Spaces:4] 1:1` on **row 67**. With 48 visible rows, rows 49 to 67 are not on the
screen, nor are the right 70 columns. The same program in `dkde-term` is right because the terminal there matches its window.

With `video=HDMI-A-1:1920x1080` (section 1) the editor fits the screen and is usable, as you confirmed; the menu bar still does not look right. Cause
(file 22): `edit` draws in 24-bit colour (menu bar `ESC[48;2;12;36;98m`, a dark blue; second bar `ESC[48;2;44;44;44m`; text `ESC[38;2;255;255;255m`)
and asks the terminal for its palette (`OSC 4`, `OSC 10`, `OSC 11`), which the Linux console never answers. The console reduces 24-bit
backgrounds to its 8 colours, counting a channel only at 128 or above, so both dark backgrounds become **black**; the console's own cell
attributes show the menu row as white and light cyan on black (hotkey letters light cyan). So the menu bar has no bar. Not a fault of the console
size. The user reports that Ubuntu's `edit` renders the same at a tty, so this is how the editor and the Linux console behave, not something we broke. Only if
wanted: `msedit` using the 16 indexed colours when `TERM=linux`, or a console that draws true colour (dkconsole, which the images can use). None done.

## 3. Switching between consoles: the right-hand Alt key

What the recorder saw on your real keyboard (file 16, raw key codes with the active console):

- at 376 to 381 s: Right Ctrl + Right Alt + F-keys on tty1: **no console change**, though every key reached the kernel;
- at 521 to 529 s: Left Alt + F1 to F6: every press switched the console.

Why: in the kernel's console keymap (`loadkeys us`, file 05) **Right Alt is AltGr**, and with Ctrl held the keymap column for Ctrl+AltGr has
no console binding. The Linux console binds Alt+Fn and Ctrl+Alt+Fn for the Left Alt only. The desktop compositor (xkb) treats both Alt keys
alike, so Ctrl+Right Alt+Fn works there and takes you to a text console, where the same keys then do nothing. That is "swap to a tty but not
back or to any other tty". Also, Right Alt + Fn alone selects consoles 13 and up (empty, a dead screen).

Everything else works (file 10, with a virtual keyboard): ioctl switching tty1<->tty2, tty1<->tty3, tty1->tty7 in 0.05 s, the compositor
re-enabling itself on tty7, Alt+Fn and Ctrl+Alt+Fn with the left keys from tty1, tty2 and tty3.

Fix, verified on the running machine (file 10): load an overlay after `us` (file 11, `loadkeys -q /tmp/ralt.map`) that makes keycode 100
(Right Alt) act as Alt in every column the keymap uses. Before: Right Ctrl + Right Alt + F2 stays on tty1. After: it switches to tty2, as
do Left Ctrl + Right Alt + F2, Right Alt + F2 and the left-hand keys. The keymap was restored to `us` afterwards. (My first try, one line
`keycode 100 = Alt` for the plain column only, did not work: with Ctrl held the console looks up another column.)

This is what this Ubuntu system does (file 19): its generated console keymap (`console-setup`) sets both Alt keys to plain `Alt` and both Ctrl
keys to `Control` in all 128 modifier columns, so Left and Right Ctrl+Alt+F1 to F7 all switch consoles. The overlay copies that behaviour for
the columns our `us` keymap uses.

**Revised 2026-12-02:** the fix to use is the smaller map `ctrl-altgr-fn.map` (only Ctrl+AltGr+F1..F12 are bound; every layout, nothing typed is affected), verified on a clean boot (file 33); `ralt-is-alt.map` is only for layouts without AltGr characters. (A note on testing: `loadkeys us` does not undo an earlier overlay; my first "stock" results on one boot were wrong for that reason, and only a reboot gave a clean baseline.)

Where to put it: the live image has **no `keymap` service**, so the console runs the kernel's default map (same AltGr). On an installed system
dkinstaller writes `/etc/dinit.d/keymap` (`command = /usr/bin/loadkeys -q us`; no package owns it), so for installed systems the change is
`loadkeys -q us /usr/share/.../ralt.map` there, in dkinstaller. For the live image a service in dinit-services would load it. Not
implemented: it touches the service dkinstaller writes. Until then the live image's issue text says to use the left Alt key (written, below).

Seen at every switch, not a failure: the compositor logs `[ERROR] drm.c:1386 connector HDMI-A-1: Failed to disable CRTC 152` when it
gives up the seat (file 08), a message from its DRM backend.

## 4. The issue file never printed

All consoles show only `dakota login:` although `/etc/issue` is there (`Welcome (\l)`) (file 13). `strace` of `agetty tty8` (file 12) shows it
reads `/etc/login.defs` and then goes straight to the prompt; it never opens `/etc/issue`. With `agetty --issue-file /etc/issue tty8` the
console shows `Welcome (tty8)`, so the file and the `\l` escape are fine.

Cause, from util-linux 2.42.4's `term-utils/agetty.c`: the default issue files (`/etc/issue`, `/etc/issue.d`, `/run`, `/usr/lib`) are read
inside `#ifdef ISSUEDIR_SUPPORT`, which needs `HAVE_SCANDIRAT`. musl has no `scandirat` (our configure log: `checking for scandirat... no`), so
that block is compiled out, and no code reads the plain file. Only `--issue-file` works. Upstream's fallback for a missing `scandirat` is to print nothing.
(Every live image that sets `issue` is affected; so is the text dkinstaller writes on installed systems.)

Fix written: `packages/u/util-linux/patches/agetty-issue-without-scandirat.patch` (reads `/etc/issue` when `scandirat` is missing),
util-linux r6. It applies cleanly to the 2.42.4 source (dry run). Not built. After a build, the test is: run
`openvt -c 8 -f -- /sbin/agetty tty8 linux-c` and read `/dev/vcsu8`; it should show the issue text.

"Tell the user what tty they are on": the images' issue texts already do, with `\l` (`FenrirOS \r (\l): desktop system. This is a text
console. The desktop is on console 7...`); they never showed because of this bug. I changed the Alt hints in `images/dkde-devel.toml` and
`dkde-devel-cli.toml` to `Ctrl+Alt+F1..F7` with a note to use the left Alt key. dkinstaller replaces the text on an installed system with
`Welcome (\l)`; it could say more (the console number is there already).

## 5. `dkinstall-auto` on the installed system (dkinstaller / images)

`dinitctl list` shows `dkinstall-auto (waiting for console)` and the `boot` service never reaching started. The live images list it under
`services` (`images/dkde-devel.toml`, `dkde-devel-cli.toml`, `dkde.toml`, `rescue.toml`), which makes
`/etc/dinit.d/boot.d/dkinstall-auto`; the installer copies the live system, and nothing in dkinstaller's source removes the link. The service
has `options: starts-on-console` and `loginready` already holds the console, so it never starts. Harmless in effect, but `boot` never completes.
File 07. A live boot probably does the same; not checked.

## 6. dkde-greeter

`Gtk-WARNING: Unable to acquire session bus: Cannot autolaunch D-Bus without X11 $DISPLAY` at 22:55:18, then the window maps fine
(file 08): the greeter runs without a session bus.

## 7. Sound

Only the USB card exists. `snd_hda_intel`: `Cannot probe codecs, giving up`; the SOF modules (`snd_sof`, `snd_sof_pci_intel_tgl`) are loaded, but
`/lib/firmware/intel/sof*` does not exist; the kernel has `CONFIG_SND_SOC_SOF_ALDERLAKE=m` (file 06). Likeliest cause: the Sound Open Firmware
files are not on the system. Recipe written: `packages/s/sof-firmware` (sof-bin 2026.09.2, about 57 MB installed). Not built; whether it brings
the TV's HDMI audio up is not tested.

## 8. Microcode

The kernel prints `x86/CPU: Running old microcode` and `/sys/devices/system/cpu/vulnerabilities/old_microcode` says **Vulnerable** (revision
0x1a, from the BIOS). The system has no Intel microcode: `firmware-linux` has AMD's only (files 14, 15; no `/lib/firmware/intel-ucode`).
Installed boot entries have no `initrd` line (`/boot/dklilo.conf`), and the kernel has `CONFIG_MICROCODE=y`, `CONFIG_MICROCODE_LATE_LOADING` off,
so microcode has to come early, in an initramfs in front of everything. dklilo joins repeated `initrd =` lines in order.

Recipe written: `packages/c/cpu-microcode` (Intel's data files 20261110, plus AMD's from `firmware-linux-amd-ucode`, as the user asked): the per-CPU
files in `/usr/lib/firmware/intel-ucode` and one early cpio, `/boot/microcode.img`, holding both makes' files. The image command was tested locally
(valid newc cpio, identical on two runs, 19 MB). The live ISOs' boot menus list it before the initramfs (`src/image.zig`); the installed system's boot entries
need `initrd = /boot/microcode.img` first, which dkinstaller or `dklilo config` writes (`docs/requests-2026-12-01-dkinstaller-dklilo.md`). Not built; not tested on the machine.

## 9. Console speed

File 09: 20,000 lines of 90 characters took 0.07 s on a console that is not displayed and 3.82 s on the displayed one (5,232 lines/s), at
2.1 GHz with `powersave`, a 1920x1080 32-bit framebuffer and no fbcon acceleration. Part of the cost is the large console that the screen
cannot show; compare after fixing 1.

## Kernel options and firmware: what the machine says is missing

Firmware that loaded: i915 DMC, GuC and HuC; rtw88 Wi-Fi; the Realtek Bluetooth (`rtl8821c_fw.bin`); the wired r8169. **Missing:** Intel
microcode (8) and SOF (7). Nothing else logged a failed firmware load.

Kernel options (file 15): the hardware here is covered (i915 and xe, SOF Alder Lake, TPM, PMC, thermal, MMC, Intel HID, intel_pstate with
schedutil). Optional, none needed for this machine: `CONFIG_ITCO_WDT` is off (there is no `/dev/watchdog`); only the 8x8 and 8x16 console
fonts are built, so a large screen gets a very wide console (the larger Terminus fonts, `FONT_TER16x32`, need `CONFIG_FONTS`; not tested);
`CONFIG_FRAMEBUFFER_CONSOLE_DEFERRED_TAKEOVER` is off (no effect seen). The SPI flash controller and the shared SRAM have no driver
(harmless). BIOS noise, not ours: ACPI errors for `TXHC.RHUB.SS01/SS02`, `intel-hid: failed to enable HID power button`, `r8169: can't
disable ASPM`, one USB device without an interrupt endpoint.

## Wider sweep of the running system (the machine, 2026-12-02, files 23 to 31)

Checked and fine: KVM (`/dev/kvm`, `kvm_intel`), the TPM (`/dev/tpm0`), temperatures (49 C at idle), the firewall (firewalld, nftables), TRIM support, Mesa's Intel
OpenGL (iris) and Vulkan (anv) drivers, the desktop's own logs (only GTK warnings), Wi-Fi signal (-30 dBm). SSH with root and a password is the user's own choice
in the installer (it warned; the installer by default asks to import or create a key). The current desktop session was started by hand from tty1, so its messages go
to the terminal and not to `session.log`, as the script says; both are not bugs.

| What | Verdict | Owner | Data |
|---|---|---|---|
| **Wi-Fi reassociates every 30 to 80 s.** In 35 minutes: 40 associations, 34 `denied association (code=53)`, 114 `SCAN-FAILED ret=-22`, 76 "connected"; NetworkManager restarts DHCP each time (the address stays). Signal is excellent. Looks like random-MAC scanning and PMKSA caching not working with the rtw88 driver and this access point; the cause is not confirmed. Suggested test: `wifi.scan-rand-mac-address=no` in a NetworkManager conf.d file (a change on the machine, and the machine's only link) | **Bug, cause suspected** | our NetworkManager configuration / rtw88 | 24 |
| **`ttyS0` login restarts every 10 s** (`agetty: failed to get terminal attributes: I/O error`, 491 times in 80 minutes): the kernel registers a serial port with nothing behind it. Fix written: `restart-limit-*` in `dinit-services` r15 (checked that `dinit` 0.23 has the options; not built) | **Bug, fix written** | our dinit-services | 23 |
| **No time synchronisation:** `chrony` is installed and has a service, but `chronyd` is not enabled; the clock comes from the RTC; time zone UTC | gap | images (enable `chronyd`) | 23, 25 |
| **No swap and no zram** (8 GB RAM; builds, browsers and the LLM tools will meet the OOM killer) | gap, decision | installer or images | 23 |
| **No Bluetooth service:** `bluez` is installed, the adapter works (`hci0`), `bluetoothd` is not enabled | gap | images | 25 |
| **No audio server runs:** PipeWire, WirePlumber and `pipewire-pulse` are installed, and `dkde-session` does not start them. The USB sound card exists; nothing plays | **gap** | dkde (session autostart) or dinit user services | 31 |
| **No desktop portal:** `xdg-desktop-portal` and the `-gtk`, `-wlr` backends are packages in the repository, but none is in the image (only `labwc-portals.conf` is). Firefox logs `Failed to open portal` and `Server is missing xdg_foreign support` | gap | images and desktop-dkde (packages exist) | 28, 31 |
| **No Intel video decode:** `libva` and Mesa are installed, but no VA-API driver for Intel (`iHD`, package `intel-media-driver`, with `gmmlib`, and `libva-utils` for `vainfo`) exists in the repository; Mesa's VA drivers are for AMD and NVIDIA only. Firefox and `mpv` decode on the CPU | **missing packages** | our packages | 25, 26 |
| **The compositor ends with `Assertion failed: wl_list_empty(&backend->events.new_input.listener_list) (backend/backend.c: wlr_backend_finish: 51)`** after `Failed to wait for libseat event`, when the session is stopped (the shutdown of the earlier session; its log ends there) | **bug** | dkde-compositor | 29 |
| GTK: `Use GtkSettings:gtk-interface-color-scheme instead` on every dkde app start; `Duplicate call to gdk_frame_timings_presented() with different values` (presentation time 0.6 to 0.8 ms off) | minor bugs | dkde, dkde-compositor | 28 |
| **SELinux is built into the kernel but off** (`getenforce`: Disabled; `/sys/fs/selinux` absent), although the images carry the policy; **AppArmor is not built** (`CONFIG_SECURITY_APPARMOR` not set) though the kernel's LSM list names it and dkde has an AppArmor settings page. `securityfs` is not mounted (`/sys/kernel/security/lsm` missing) | decision | kernel config and images | 25, 27 |
| No `fstrim` schedule (no cron): the SSD supports TRIM (2 GB per command) | gap | images or installer | 28 |

Kernel options worth enabling, none needed by this machine (files 26, 27): `CONFIG_FONTS` with `FONT_TER16x32` (larger console font; with only the 8x8 and
8x16 fonts a 4K screen gets a tiny console), `USERFAULTFD` (QEMU live migration), `CHECKPOINT_RESTORE` (podman and CRIU), `THUNDERBOLT` (USB4 on newer
machines), a watchdog (`WATCHDOG_CORE`, `ITCO_WDT`; there is no `/dev/watchdog` at all), `INPUT_JOYDEV` (old games), `AQUANTIA ATLANTIC`
(that make of Ethernet). `AppArmor` if the AppArmor page is to work. Not a problem: the kernel's own crypto library does AES (`aes-lib`), which is why
`CRYPTO_AES_NI_INTEL` is not set; I did not check that it uses AES-NI.

### Decided (the user, 2026-12-02) and what was done in the repository (none of it built yet)

Yes to all of: `chronyd`, `bluetoothd`, zram swap, the desktop portals, PipeWire started with the session, the Intel media driver; and `nroff` was reported missing.

- images (dkde-devel, dkde-devel-cli, dkde): services `zram-swap`, `chronyd`, `bluetoothd` enabled; packages `groff` (`nroff`; also in the hyprland image), `intel-media-driver`, `libva-utils`, `base-doc`.
- `dinit-services` r15: the `zram-swap` service and script (tested on the G3S: a 3.8 GB zstd swap at priority 100, a second start changes nothing, stop removes it; file 32).
- `desktop-dkde` r10: `xdg-desktop-portal` and `xdg-desktop-portal-gtk` (the wlr backend for screen capture stays in wip/queue).
- `dkde-compositor` r2: a patch that starts PipeWire, WirePlumber and `pipewire-pulse` in the default autostart (also asked of upstream).
- new packages `gmmlib` 22.10.2, `intel-media-driver` 26.3.5 (the VA-API driver `iHD`), `libva-utils` 2.24.0 (`vainfo`). The media driver is a large C++ build and has not been tried: expect work when it first builds.
- documentation: 330 `-doc` packages of installed packages were missing (no manual for `dinit`, `coreutils`, `bash`, `sudo` ...; the `dklilo` docs were installed). The user's rule: not everything needs its docs preinstalled, only the core of the system, whose documentation helps when something breaks. New meta package `base-doc` (the Linux and POSIX manual pages and 68 core `-doc` packages: dinit, coreutils, util-linux, bash, kbd, boot loaders, network and firewall services, SELinux, disk tools ...; about 6 MB compressed) is in the images. The `dkbuild image` option `docs = true` (every installed package's `-doc`) exists but is not used. Regular troff pages render through dkman without `nroff`.

## General use: can the system build software, and what else is missing (2026-12-02, files 35 to 40)

**Building (file 36, on the G3S itself, 4 cores).** Passed: C, C static, C++23 with libc++ (`<format>`, threads, exceptions), C++ static, gcc-16 C, Rust (`rustc`, `cargo`, and a crate
fetched from crates.io), Zig, `nasm`, assembling with `clang -c`, `gdb`, `strace`, `valgrind`, an autotools build (GNU hello: configure, make, make check), `zstd` with
`make -j4` (32 s), `fmt` with CMake and Ninja plus its tests (10 s), a Python venv with `pip`. The toolchain is clang 23 with LLD, `make`, `ninja`, `cmake` 4.5, `meson`,
autoconf/automake/libtool, bison, flex, perl, Python 3.14, Rust 1.99, `ccache` (file 35). Left out on purpose: `go`, `ruby` and a plain `as`.
Problems found:

| What | Detail |
|---|---|
| **No package repository on an installed system** (known, planned) | `/etc/apk/repositories` has only a commented line for a repository disc. `apk update` knows the 1,169 installed packages and nothing else, so `apk add zlib-devel` says "no such package" (file 39). Not a bug: there is no server yet and every system is local. The user's plan (2026-12-02): the build computer is set up to update from the local repository after the stage 3 repository build; before a public release the repository line must point at a real host, not the build desktop |
| **Almost no development headers** | `zlib.h`, OpenSSL, curl, ncurses, readline, glib, GTK, Wayland, libdrm, libffi, `Python.h` ... are all missing: `meson` could not find glib; Python C extensions cannot be built. Only the toolchain and build tools are in `base-devel` (file 38) |
| **C++ built with `g++-16` does not run** | the binary needs `libstdc++.so.6` and `libgcc_s.so.1`, which are in `/usr/lib/gcc16/lib`: not on the loader's path, and the binary has no run path. It works with `LD_LIBRARY_PATH` or `-static-libstdc++ -static-libgcc`. (The ISO test only runs C with gcc-16.) Fix for the next gcc bump: a run path from the gcc specs (as emacs's recipe sets by hand); `/etc/ld-musl-x86_64.path` would have to list every directory, and a mistake there breaks every program |
| `yacc` is missing | some projects call `yacc` (a wrapper for `bison -y`); `wget`, `perf`, `ltrace` and `bear` are also absent (not decided) |

**Kernel options for general use (file 37; names checked against the 7.3.6 Kconfig files, since some were renamed: `USB4` is Thunderbolt and is on; `USB_RTL8152` is on; `TIGON3` is on).**
2,685 options are enabled. Not enabled and worth considering, most important first:

- Secure Boot (planned): `SECURITY_LOCKDOWN_LSM`, `MODULE_SIG` with `MODULE_SIG_ALL` and `MODULE_SIG_SHA512`, `SYSTEM_TRUSTED_KEYRING`, `SECONDARY_TRUSTED_KEYRING`, `INTEGRITY_MACHINE_KEYRING`, `KEXEC_SIG`.
- Tracing and BPF: `DEBUG_INFO_BTF` and `DEBUG_INFO_BTF_MODULES` (needed by bpftrace and CO-RE tools), `FUNCTION_TRACER`, `DYNAMIC_FTRACE`, `PSTORE_RAM`.
- Containers and virtualisation (Podman, Incus planned): `CFS_BANDWIDTH` (CPU limits), `NETFILTER_XT_MATCH_COMMENT`, `NETFILTER_XT_MATCH_MULTIPORT`, `IP_NF_NAT`, `IP_NF_FILTER`, `IP_VS`, `CHECKPOINT_RESTORE`, `USERFAULTFD`, `VIRTIO_FS`, `VIRTIO_BALLOON`, `TCG_VTPM_PROXY`.
- Running FenrirOS as a guest: `HYPERV` with `HYPERV_NET`, `HYPERV_STORAGE`, `DRM_HYPERV`, `HYPERV_UTILS`, `HYPERV_BALLOON` (Hyper-V is common on a Windows host), `VMXNET3`, `VMWARE_BALLOON`, `DRM_QXL`, `XEN`.
- Hardware: `SND_SOC_INTEL_SOUNDWIRE_SOF_MACH` (SoundWire laptops), `SURFACE_AGGREGATOR`, `RT2800USB`, `RTL8192CU`, `MT7915E`, `BT_HCIUART`, `USB_NET_CDC_MBIM` with `MHI_WWAN_MBIM` (mobile broadband), `USB_NET_CDC_EEM`, `USB_NET_SMSC95XX`, `ICE`, `I40E`, `BNXT`, `BNX2X`, `MLX5_CORE`, `AQTION`, `SENSORS_IT87`, `VIDEO_OV2740`, `VIDEO_OV5675`, `INTEL_VSC` (laptop cameras), `SCSI_UFSHCD`, `POWERCAP` with `INTEL_RAPL_CORE`, old laptops (`LG_LAPTOP`, `SONY_LAPTOP`, `PANASONIC_LAPTOP`, `ACPI_TOSHIBA`).
- Scale: `NR_CPUS` is **64**; a machine with more logical CPUs loses the rest (raise it, or `MAXSMP`).
- Hardening defaults: `INIT_ON_ALLOC_DEFAULT_ON`, `SHUFFLE_PAGE_ALLOCATOR`, `LEGACY_VSYSCALL_NONE`, `SCHED_STACK_END_CHECK`, `BUG_ON_DATA_CORRUPTION`, `LIST_HARDENED`, `KSTACK_ERASE`.
- Also: watchdog support (`WATCHDOG_CORE`, `ITCO_WDT`, `SOFT_WATCHDOG`), console fonts (`FONTS`, `FONT_TER16x32`, `FONT_AUTOSELECT`), AppArmor (if the settings page is to work), `IMA` and `EVM` (optional), `INPUT_JOYDEV` (optional), `BLK_SED_OPAL`, `DM_INTEGRITY`.

**System defaults (file 40).**

| What | Detail |
|---|---|
| No locale set | `LANG` is empty and there is no `locale` command (musl); `C.UTF-8` is what programs expect |
| No CJK fonts | 4,389 fonts, but Japanese and Chinese fall back to DejaVu Sans, which has no such glyphs |
| Nothing applies sysctl settings | no `sysctl` service; `/etc/sysctl.conf` is empty and `/etc/sysctl.d` does not exist. So `fs.protected_symlinks` and `fs.protected_hardlinks` are 0, `kernel.kptr_restrict` and `kernel.dmesg_restrict` are 0, the queue discipline is `pfifo_fast`, `vm.swappiness` is 60 |
| No scheduler | no cron, no `logrotate` binary (only a `firewalld` rotate file), no periodic `fstrim`: logs grow without limit, the SSD is never trimmed |
| User groups | the first user is in `wheel`, `video`, `render` only; not in `dialout` (USB serial adapters give "permission denied") |
| Fine | `/dev/kvm`, TPM, temperatures, TLS/CA certificates (237), `ptrace_scope=1`, ASLR, SSH host keys, `sudo` for `wheel` |

## Other things seen (information only)

- the firmware boot list still has stale AlmaLinux and Windows entries; dklilo is first.
- the installed root partition is labelled `dkrescue`, the 512 MB boot partition `ESP`.

## What I changed on the machine

- loaded `uinput` for key tests and removed it again; loaded a keymap overlay and restored `us` (live only, reset by a reboot).
- mounted `debugfs` to read display state, and unmounted it again each time.
- switched consoles many times (ending on tty1); ran `edit` on tty2 and `agetty` on tty8 for tests and stopped them.
- left files in `/tmp`: `rec.py`, `keyrec.txt`, `vcs.py`, `ralt.map`, `ag2.strace`, `agetty.strace`, `issue.out`.
- **edited `/boot/dklilo.conf`** for the console tests: added a `dkrescue-video` entry and made it the default; four reboots in all. The
  original is saved as `/root/dklilo.conf.orig`. **The test entry is the default** (now `video=HDMI-A-1:1920x1080`); the user said to leave it for now.
- the dkde session runs on tty7. Nothing else under `/etc` or the package database was touched.

## dklilo

- `dklilo check` fails on the installed system even for the working config: `cannot open /dev/root: FileNotFound` (the system boots with
  `root=PARTUUID=...`, so there is no `/dev/root`). `dklilo check --device /dev/sda3 FILE` ignores FILE and re-checks the config it finds
  on the device (file 17). I validated test configs with a temporary `/dev/root` link.
- it warns `the configuration's filesystem was not unmounted cleanly; the loader may see older files`: the loader reads the filesystem without
  replaying its journal, so a config edited while the system runs is seen only after a clean shutdown.
