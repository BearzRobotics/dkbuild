# FenrirOS on WSL2

Two root filesystem tarballs for the Windows Subsystem for Linux 2:

| File | What it is |
|---|---|
| `fenriros-wsl.tar.gz` | **the** WSL image (the default; no graphical userland): the base system, command line only, with `apk`, `sudo`, `vim`, networking tools and the manuals |
| `fenriros-wsl-dkde-devel.tar.gz` | optional, for people who want it: the package set of the dkde-devel ISO (DKDE desktop, compilers, Firefox, Flatpak, qemu, the development tools), without what WSL provides itself and without ZFS |

Both have the project's repository in `/etc/apk/repositories` (stable on, unstable as a comment), so `apk update && apk upgrade` works after an import. These are new: report what fails. Tested on a real Windows 11 PC (WSL 3.0.5, 2026-12-15): after the `mountFsTab` fix below both start, the default user and `apk` work, and WSLg is wired up (Firefox 161 runs from the dkde one).

## What is different on WSL

- WSL has its own Linux kernel. The tarballs hold no kernel, boot loader, initramfs, firmware or installer.
- WSL does not start the distribution's init by default: WSL's own `/init` is PID 1, and `dinit` and its services do not start. A program that needs a
  running service (NetworkManager, firewalld, elogind, cron) has to be started by hand, or is not useful here. WSL can start more at boot: `/etc/wsl.conf`
  takes `[boot] command=` (a command run as root at each start) and `systemd=true` (systemd as PID 1's child; FenrirOS has no systemd, so it does not apply).
  Starting `dinit` from `[boot] command=` is the way to get the services, and `wsl-setup` does not set it. Network, the clock and
  `/etc/resolv.conf` come from Windows.
- **No dkconsole, no login console at all.** `dkconsole` (the text login console of the other images) is not in the WSL tarballs. It draws on a Linux virtual
  terminal through the display (KMS/DRM or the framebuffer), and WSL2's kernel gives a guest neither: there are no real virtual terminals and no display
  device to draw on (WSLg is a Wayland/X11 window system for single programs, not a console; the GPU device `/dev/dxg` is for compute and rendering, not a screen).
  People have asked for a basic framebuffer for WSL; as far as we know it does not exist. The Windows terminal (Windows Terminal, or the console window) is the
  terminal emulator here, as `dkde-term` or Ghostty is on a Linux desktop, and WSL starts your shell on a pseudo-terminal itself, so no login console (`agetty` or `dkconsole`)
  is run by default. Even with an init started from `/etc/wsl.conf`, `dkconsole` would have no virtual terminal or display to draw on. The `dkconsole` package is still in the repository (`apk add dkconsole`), but nothing on WSL uses it (the dkde-devel images use it from `tty2`, with `agetty` left on `tty1`).
- Graphical programs show on the Windows desktop through WSLg (Windows 11, or Windows 10 with a current WSL). The dkde desktop session itself
  (`dkde-session`) is not started; run single programs.
- There is no preset user. A fresh import starts as root; the first login runs `wsl-firstrun` (package `wsl-setup`), which asks for a user name and a password, creates the user (in wheel, video, render, audio, input and the like, so `sudo` works) and makes it WSL's default. It runs once; run `wsl-firstrun` as root and remove `/var/lib/wsl-setup/done` to ask again. The user is the default from the next start (`wsl --terminate FenrirOS` in PowerShell).
- `/etc/wsl.conf` comes from `wsl-setup`: systemd off, the Windows `PATH` not appended, the default user added by the first-run script.

## Install by hand

You need WSL 2: in a PowerShell window, `wsl --version` should answer (`wsl --update` brings it up to date).

1. Copy the `.tar.gz` and its `.sha256` file to the Windows PC. Check the copy (PowerShell):

   ```powershell
   (Get-FileHash .\fenriros-wsl.tar.gz -Algorithm SHA256).Hash.ToLower()
   Get-Content .\fenriros-wsl.tar.gz.sha256
   ```

   The two hashes must be the same.

2. Import it. The last path is where Windows keeps the virtual disk (it needs several GB for the dkde one):

   ```powershell
   wsl --import FenrirOS C:\WSL\FenrirOS .\fenriros-wsl.tar.gz --version 2
   ```

   For the dkde-devel one use another name: `wsl --import FenrirOS-dkde C:\WSL\FenrirOS-dkde .\fenriros-wsl-dkde-devel.tar.gz --version 2`

3. Start it: `wsl -d FenrirOS`. You start as root and are asked for a user name and password; then you are logged in as that user.

4. Look around:

   ```sh
   id                     # your user, with wheel
   cat /etc/os-release
   sudo apk update        # needs network
   sudo apk add htop      # a package from the repository, if the repository is reachable
   ```

   Packages: `/etc/apk/repositories` holds the FenrirOS repository (`https://repo.fenriros.dev`; stable on, unstable as a comment, see `updating.md`), so `sudo apk update && sudo apk upgrade` work. The
   stable channel has no snapshot yet: until it does, remove the `#` in front of the unstable line. An older import has no such line; add it by hand. `apk upgrade` does not add packages: a system imported
   before `base` depended on `dksysconf` needs `sudo apk add dksysconf` once.

5. Graphics test (the dkde one): `wsl -d FenrirOS-dkde`, then start a program, e.g. `firefox`.

## Remove it

```powershell
wsl --unregister FenrirOS
```

This deletes the distribution and its disk.

## If it does not work

- Every `wsl -d FenrirOS ...` stops at once with `Catastrophic failure`, `Wsl/Service/E_UNEXPECTED` (the kernel log, `dmesg` in another distribution, says "Distribution FenrirOS init process exited"):
  WSL read `/etc/fstab`, which lists `/proc`, `/sys`, `/dev`, `/run` and cgroup2, and mounting them again breaks WSL's init. Found on a real Windows 11 PC on 2026-12-15 (WSL 3.0.5). `wsl-setup` r2
  puts `[automount] mountFsTab=false` in `/etc/wsl.conf`; an older import needs that line added by hand (mount its `ext4.vhdx` with `wsl --mount --vhd ... --bare` after `wsl --shutdown`, or import again).

- `wsl --import` says the file is not valid: the copy is damaged (compare the hashes) or the file has the wrong extension.
- `wsl -d FenrirOS` logs in as root after the setup was done: `/etc/wsl.conf` was not read yet. Run `wsl --terminate FenrirOS` and start again, or `wsl -d FenrirOS -u YOURUSER`.
- No network: `cat /etc/resolv.conf` should have a nameserver (WSL writes it).
- Anything else: copy the exact message, and the output of `wsl --version`.

## How these were made

`dkbuild image images/wsl.toml` and `images/wsl-dkde-devel.toml` make a root filesystem (`tar.zst`) from the repository, then
`tests/wsl-tarball.sh` adds `/etc/wsl.conf` and compresses it with gzip (every WSL version reads it).
