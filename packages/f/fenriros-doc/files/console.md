# The text console

## Virtual terminals and keys

- The text consoles are `tty1` to `tty6`; the graphical session of the dkde images runs on `tty7`. Ctrl+Alt+F1 to F7 switch between them, with the left or the right
  Alt (on the console the right Alt is Alt, not AltGr), as on other Linux systems. The `keymap` service loads the chosen layout and then
  `/usr/share/keymaps/fenriros/ctrl-altgr-fn.map`, which adds this for every layout. The login text (`/etc/issue`) names the console you are on.
- `ttyS0` is the serial console (115200). It stops restarting when the machine has no serial port, and then shows as a failed service in `dinitctl list`.
- Keys that change the layout: `loadkeys` merges a map over the earlier ones; only a reboot returns to the start.

## Who runs the login

- **agetty** on every console (util-linux): the default so far.
- **dkconsole** (`/stuff/git/dkconsole`, package `dkconsole`, 0.4.0-rc2) draws the login on the display (KMS/DRM, no X or Wayland), runs the
  login on a pseudo-terminal with a terminal emulator, and hands the console to a plain getty when it cannot start or crashes three times in a minute. The images
  `dkde-devel` and `dkde-devel-cli` use it for `tty2` to `tty6` (`console = "dkconsole"`, `console_first = 2`, `console_vts = 6`), with `tty1` staying on agetty
  as the way in if it fails. The one console that logs a user in at boot stays on agetty. The WSL2 tarballs do not use it: WSL has no virtual terminals or display
  to draw on (see `wsl2.md`).
- Settings: `/etc/dkconsole/config.toml` (`[console]` for all, `[vt.N]` for one); `dkconsole config list|get|set|reset`, `dkconsole report` (as root) for a bug report,
  `dkconsole recovery status` for the crash record. `mode = "1920x1080@60"` and `display` choose the display mode and connector.

## The console is too big for the screen

Seen on a GMKtec G3S with a TV on HDMI (2026-12-01): the firmware hands the kernel a 1920x1080 framebuffer, the TV's own mode is 1360x768, so the text console is
cropped. Other distributions do not show it. The way around it for now is a kernel option, `video=HDMI-A-1:1920x1080` (the connector name is in
`/sys/class/drm/*/status`); the fix wanted is in the boot loader (dklilo choosing the display's native mode), asked of dklilo in `docs/requests-2026-12-01-dkinstaller-dklilo.md`.
dkconsole's `mode` setting may also help on real hardware (not tried).

## Checked

- agetty consoles, Ctrl+Alt+Fn switching and the issue text: QEMU boot tests and the G3S (2026-12-01 and 02).
- dkconsole: only upstream's QEMU tests so far; not yet in an image or on a real machine here. The images' boot test checks it from the next ISO set.
