# The text console

## Virtual terminals and keys

- The text consoles are `tty1` to `tty6`; the graphical session of the dkde images runs on `tty7`. Ctrl+Alt+F1 to F7 switch between them, with the left or the right
  Alt (on the console the right Alt is Alt, not AltGr), as on other Linux systems. The `keymap` service loads the chosen layout and then
  `/usr/share/keymaps/fenriros/ctrl-altgr-fn.map`, which adds this for every layout. The login text (`/etc/issue`) names the console you are on.
- `ttyS0` is the serial console (115200). It stops restarting when the machine has no serial port, and then shows as a failed service in `dinitctl list`.
- Keys that change the layout: `loadkeys` merges a map over the earlier ones; only a reboot returns to the start.

## Who runs the login

- **agetty** on every console (util-linux): on `tty1`, and everywhere on most images.
- **dkconsole** (package `dkconsole`) draws the login on the display (KMS/DRM, no X or Wayland), runs the
  login on a pseudo-terminal with a terminal emulator, and hands the console to a plain getty when it cannot start or crashes three times in a minute. The `dkde` and `dkde-devel` images use it for `tty2` to `tty6` (`console = "dkconsole"`, `console_first = 2`, `console_vts = 6`), with `tty1` staying on agetty
  as the way in if it fails. The one console that logs a user in at boot stays on agetty. The WSL2 tarballs do not use it: WSL has no virtual terminals or display
  to draw on (see `wsl2.md`).
- Settings: `/etc/dkconsole/config.toml` (`[console]` for all, `[vt.N]` for one); `dkconsole config list|get|set|reset`, `dkconsole report` (as root) for a bug report,
  `dkconsole recovery status` for the crash record. `mode = "1920x1080@60"` and `display` choose the display mode and connector.

## The console is larger than the screen

Some TVs report one resolution and are driven at another. Add `video=<connector>:<mode>` to the kernel command line, for example
`video=HDMI-A-1:1920x1080`; connector names are in `/sys/class/drm/`.
