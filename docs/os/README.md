# FenrirOS handbook

These pages are about the system you run. On an installed system they are in `/usr/share/fenriros/handbook/`.

## Installing

| Page | About |
|---|---|
| [installing.md](installing.md) | the ISOs, the installer, what it asks |
| [dual-boot.md](dual-boot.md) | keeping Windows |
| [manual-install.md](manual-install.md) | installing by hand |
| [filesystems.md](filesystems.md) | ext4, btrfs, XFS, ZFS, encryption, other drives |
| [boot-loader.md](boot-loader.md) | dklilo, GRUB, systemd-boot |
| [repository-iso.md](repository-iso.md) | packages without a network |
| [wsl2.md](wsl2.md) | under Windows Subsystem for Linux |

## Using the system

| Page | About |
|---|---|
| [documentation.md](documentation.md) | finding and reading manuals (`dkman -b`) |
| [shells.md](shells.md) | dksh, bash, dash, util-unix sh |
| [updating.md](updating.md) | apk: installing, updating |
| [milestones.md](milestones.md) | version numbers, and the archive of each milestone |
| [flatpak.md](flatpak.md) | applications from Flathub |
| [containers.md](containers.md) | Podman, Docker, Incus and Distrobox, for those who want containers |
| [mox.md](mox.md) | a mail server: mox (SMTP, IMAP, webmail), and the DNS it needs |
| [prosody.md](prosody.md) | a chat server: Prosody (XMPP) |
| [vaultwarden.md](vaultwarden.md) | a password vault: Vaultwarden (Bitwarden-compatible) |
| [vpn.md](vpn.md) | reaching your network from outside: WireGuard, OpenVPN, headscale |
| [remote-desktop.md](remote-desktop.md) | reaching a desktop from another machine: wayvnc, x11vnc, xrdp, waypipe, ssh -X |
| [console.md](console.md) | text consoles |
| [kernels.md](kernels.md) | new kernels, and building your own |
| [tools.md](tools.md) | the GNU tools or the Zig tools |
| [alternatives.md](alternatives.md) | choosing between tools with the same name: `go`, the plain `gcc` names |
| [reporting.md](reporting.md) | reporting a problem with `dkreport`, which keeps your names and addresses out |

## Repair, security and internals

| Page | About |
|---|---|
| [recovery.md](recovery.md) | a system that will not boot, lost passwords, static tools |
| [initramfs.md](initramfs.md) | finding and opening the root file system at boot |
| [selinux.md](selinux.md) | SELinux and dksysconf |
| [hardening.md](hardening.md) | security features of the build |
| [dkbuild.md](dkbuild.md) | how the distribution is built |

## Improving these pages

These pages are plain Markdown files in the dkbuild repository (`docs/os/`), installed by the `fenriros-doc` package. Found a mistake, or something missing? See https://fenriros.dev/contribute/ (or CONTRIBUTING.md in the repository) for how to send a fix.
