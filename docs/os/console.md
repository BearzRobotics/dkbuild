# The text console

## Virtual terminals and keys

- The text consoles are `tty1` to `tty6` (`tty1` to `tty12` can all be chosen, see below); the graphical session of the dkde images runs on `tty7`. Ctrl+Alt+F1 to F7 switch between them, with the left or the right
  Alt (on the console the right Alt is Alt, not AltGr), as on other Linux systems. The `keymap` service loads the chosen layout and then
  `/usr/share/keymaps/fenriros/ctrl-altgr-fn.map`, which adds this for every layout. The login text (`/etc/issue`) names the console you are on.
- **Consoles up to 12.** `tty1` to `tty12` (agetty) and `dktty1` to `dktty12` (dkconsole) are all installed. Every console, `tty1` to `tty12`, can be switched on or off in the installer's services list, or later with `dinitctl enable tty8` / `dinitctl disable tty8` (one login program per console: `tty8` or `dktty8`, not both). The image's defaults are `tty1` agetty, `tty2` to `tty6` dkconsole, `tty7` the graphical login, the rest off.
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

## The console font

The BIOS text console is 80x25 until a graphics driver takes over (`amdgpu`, `i915`, `nouveau`), and then the font is tiny on a large screen. FenrirOS loads a larger Terminus font when the framebuffer console appears (a udev rule runs `consolefont`; the package is `dinit-services`, the fonts come from `terminus-font`).

- `consolefont` with no argument picks the largest of `ter-v32n`, `28n`, `24n`, `20n`, `18n` and `16n` that still leaves at least 80 columns and 25 rows. A 1920x1080 screen gets `ter-v32n` (120x33); 1024x768 gets `ter-v24n`; 640x480 gets `ter-v16n`.
- The kernel limits a console glyph to 32 rows, so 80x25 cannot be reached on a Full HD screen. To keep a driver from taking over the console at all, boot with `nomodeset` or keep the module from loading; it is then 80x25 text.
- Settings: `/etc/consolefont.conf` with `FONT=ter-v24n` (or `auto`, or `none` to leave the font alone). By hand, as root: `consolefont ter-v20n`, `consolefont auto`, `consolefont none`.
- It runs on every console, the text login and the fall-back `agetty` sessions included. It does not touch dkconsole, which draws its own font. If it fails, the earlier font stays and `setfont` is retried five times at boot.
- Not tested under SELinux yet.
- All the Terminus sizes are installed (12 to 32 rows, normal `n` and bold `b`, several character sets): `ls /usr/share/consolefonts/ter-v*` lists the common ones (`ter-v12n` to `ter-v32b`; `v` is the Unicode set that covers most languages). `FONT=` takes any of them, so the automatic choice is only the default. Try one with `consolefont ter-v20b`.
