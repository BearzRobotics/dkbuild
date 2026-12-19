# Installing FenrirOS

## Which ISO

| ISO | What you get |
|---|---|
| `dkde` | the DKDE desktop, with a browser, mail, an office suite and a media player |
| `dkde-devel` | DKDE with the development tools: clang, Zig, Rust, gcc, make, cmake, git, gdb, and qemu with the UEFI firmware for testing |
| `base` | a console system |
| `rescue` | repair, recovery and backup tools (disk imaging, wiping, file systems, encrypted volumes, borg, restic, clonezilla), on the DKDE desktop |

Every ISO carries ZFS, so the installer can offer it (filesystems.md). Other desktops (KDE, LXQt, COSMIC, Hyprland, Lomiri) are not published yet.

Write it to a USB stick (this erases the stick):

```sh
dd if=fenriros.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

On Windows use any image writer in "DD" mode. Turn off Secure Boot in the firmware, then boot from the stick (often F12, F11, F8 or Esc at power on).

## Run the installer

The desktop ISOs open a terminal with instructions. The live user is `live` and has no password.

```sh
sudo dkinstall
```

Nothing is written until you have seen the summary and confirmed it (partitioning by hand with `cfdisk` is the exception, and it says so first).

## What it asks

1. **Disk and partitioning.** Erase the whole disk; install into unused space; shrink Windows; partition by hand; or use existing partitions. Keeping
   Windows: dual-boot.md.
2. **File system and encryption** (filesystems.md). ext4 is the default.
3. **Boot loader** (boot-loader.md). dklilo is the default.
4. **Other drives** to mount.
5. **Names:** hostname, root password, your user name and password, time zone, keyboard layout.
6. **Optional:** extra packages, services, SSH, network, firewall, SELinux mode.

Your user can run `sudo`, and gets dksh as its shell (shells.md).

## Logging in over ssh

A server is usually looked after from another computer, with a key instead of a password.

**Make a key** on the computer you will log in from (not on the new machine). Keep the default file name and give it a passphrase:

```sh
ssh-keygen -t ed25519
```

This makes `~/.ssh/id_ed25519` (private: it never leaves that computer) and `~/.ssh/id_ed25519.pub` (public: the server gets a copy).

**In the installer,** tick `sshd` on the services screen; the SSH screens only appear then. Choose "Set up SSH" (not "Keep the image's SSH settings"), then root login "no". For the key there are two ways:

- **From a USB stick:** copy `id_ed25519.pub` to a second stick and mount it on the live system before you start the installer (`lsblk` shows its name, then `sudo mount /dev/sdX1 /mnt`). Choose "Read a
  key file". You may then answer "keys only" to password login.
- **Over the network, after installing:** allow password login, choose "No key", and copy the key over after the first boot, from the computer that has it. `ip a` on the new machine shows its address.

  ```sh
  ssh-copy-id USER@ADDRESS
  ssh USER@ADDRESS
  ```

  Once the key login works, turn password login off **on the server**, and keep that session open until a second login has worked:

  ```sh
  echo 'PasswordAuthentication no' | sudo tee /etc/ssh/sshd_config.d/00-keys-only.conf
  sudo dinitctl restart sshd
  ```

## After the first boot

- **SELinux:** the installer's screen defaults to enforcing (selinux.md); the live ISO itself runs permissive. If something will not start or log in, boot the
  "(SELinux permissive)" entry of the dklilo menu.
- **Packages:** the installed system lists `repo.fenriros.dev` in `/etc/apk/repositories`, so `apk update` works once there is a network. No tested snapshot exists yet: what it serves today is untested (updating.md).
- **Documentation:** `dkman -b` (documentation.md).

## When something goes wrong

A failing step shows the command and its output and offers a shell. The log is `/run/dkrescue-install/install.log` on the live system, and
`/var/log/fenriros-install.log` on an installed one. If the installer cannot do what you need, install by hand: manual-install.md. If the new system does
not boot: recovery.md.

## Unattended installs

An answers file and `dkinstall.auto=1` on the kernel command line install with no questions. The format is in the dkinstaller project's
`docs/AUTOINSTALL.md`.
