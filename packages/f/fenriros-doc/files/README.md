# FenrirOS: documentation for the installed system

On an installed system these pages are in `/usr/share/fenriros/handbook/` (package `fenriros-doc`, part of `base-doc`).

dkbuild builds FenrirOS, so the documentation of what the system does belongs here too. These pages are about the system a person runs, not about building
it (that is `README.md`, `SPEC.md` and `docs/handoff.md`). Each page says what was tested and when; what has not been run says so.

| Page | About |
|---|---|
| [boot-loader.md](boot-loader.md) | dklilo: where it is on the disk, what a package upgrade does to it (nothing), how to reinstall it |
| [updating.md](updating.md) | apk: repositories, updating, installing, what an upgrade changes and what it leaves alone |
| [kernels.md](kernels.md) | installing a new kernel, building your own (own release name, initramfs, boot entry), file names, what dklilo can and cannot do |
| [tools.md](tools.md) | switching between the GNU tools and util-core / util-unix, and how to get back |
| [initramfs.md](initramfs.md) | the initramfs: RAID, LVM, btrfs, encrypted and ZFS roots, drivers, the splash screen, the text-login boot entry, boot options, arguments for init |
| [console.md](console.md) | text consoles, switching with Ctrl+Alt+Fn, agetty and dkconsole, the oversized console |
| [installing.md](installing.md) | installing with `dkinstall`: what it asks, what it sets up, what was checked |
| [manual-install.md](manual-install.md) | installing by hand, step by step, for when `dkinstall` does not work; written from the installer's log, not yet run by hand end to end |
| [repository-iso.md](repository-iso.md) | packages without a network: the repository ISO, how to use it, how it is made |
| [hardening.md](hardening.md) | what the build does for security (stack protector, RELRO, PIE) and what an audit of the packages found |
| [flatpak.md](flatpak.md) | Flatpak and Flathub: what is set up, what runs, what does not yet |
| [selinux.md](selinux.md) | SELinux (policy loading, fixing labels with restorecon, reading refusals) and dksysconf; an enforcing boot reached the desktop on 2026-12-07 |

Related, older pages: `docs/install.md` (installing by hand), `docs/initramfs.md` (the design for installed systems), `docs/dklilo-secure-boot.md`.
The people who run the system also have manual pages (`man dklilo`, `man dklilo.conf`, `man apk`).

Rules for these pages: say how it was checked (the machine, the date); do not describe behaviour that was only read in a recipe as tested; keep what is
specific to the test machines out (those are in `docs/bug-report-*.md` and `docs/bug-data/`).
