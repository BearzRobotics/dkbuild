% DKINITRAMFS(8) Version 1 | FenrirOS Manual
% Dakota Keeler and contributors
% 2026-12-26

NAME
dkinitramfs - write the initramfs that boots an installed FenrirOS system

SYNOPSIS
dkinitramfs [--root DIR] [--release RELEASE] [--name SUFFIX] [--output FILE] [--modules all|host] [--compress zstd|gzip|none] [--verbose]

dkinitramfs --list [--root DIR] [--release RELEASE] [--modules all|host]

DESCRIPTION
The kernel starts with a small file system in memory, the initramfs, before it can read your disks. Its job is to find the root file system, mount it, and hand over to the system's own init. **dkinitramfs** writes that file, **/boot/initrd.img-SUFFIX**, from what is installed on this machine.

You rarely run it yourself. A kernel upgrade runs it, and so does an upgrade of a package that adds to the image (mdadm, lvm2, cryptsetup, zfs, plymouth). Run it by hand after you change something it copies: the keyboard layout, **/etc/modprobe.d**, or your own hooks and program lists.

The image holds:

- the programs booting needs: **dksh**, which runs the image's **/init**; **dash**, for the recovery shell; **mount**, **switch_root**, **blkid** and **modprobe**;
- programs for the recovery shell, among them the editor **edit**, **lsblk**, **fdisk**, the **fsck** tools, **mdadm** and **lvm**;
- the kernel modules that may be needed before the root is mounted: storage, USB, RAID, device mapper, encryption and file systems;
- the system's modprobe settings, its console keyboard layout, and the hooks of the packages installed.

The same inputs always give the same image, byte for byte.

**dkinitramfs** and the image's **/init** are dksh scripts and need dksh 0.16.0-alpha.9 or newer. **dkinitramfs** refuses to write an image when the system's dksh is older.

OPTIONS
**--root** DIR
: Make the image for the system installed under DIR, for example a disk mounted at **/mnt** during an installation or a repair. The default is **/**, this system.

**--release** RELEASE
: The kernel the image is for: the name of its directory in **/usr/lib/modules**, such as **7.3.9-FenrirOS**. Without it, the running kernel's; when that one is not installed (or with **--root**), the newest one there.

**--name** SUFFIX
: The image is written to **/boot/initrd.img-SUFFIX**. The boot loaders pair **/boot/vmlinuz-SUFFIX** with that name, so the suffix is the kernel image's, for example **7.3-FenrirOS** for **/boot/vmlinuz-7.3-FenrirOS**. Without it, the release.

**--output** FILE
: Write the image to FILE instead. The file is written under a temporary name and renamed when it is complete, so a failure never leaves half an image behind.

**--modules** all|host
: **all** (the default) takes every storage and file system module, so the disk still boots after it moves to another machine. **host** takes only what this machine uses now (the loaded modules, the drivers its devices ask for, the file systems mounted or listed in **/etc/fstab**) plus keyboard, USB controller and encryption modules. The image is smaller, and may not boot on other hardware. **MODULES=host** in **/etc/dkinitramfs/config** makes it the default.

**--compress** zstd|gzip|none
: How the image is compressed. The default is **zstd**.

**--list**
: Print the path of every file the image would hold, and write nothing.

**-v**, **--verbose**
: Say what it does on standard error: programs left out, the number of modules, the file written.

**-h**, **--help**
: Print a summary of the options.

THE KERNEL COMMAND LINE
The image's **/init** reads these words from the kernel command line. You set them in the boot loader (see EXAMPLES).

**root=**/dev/NAME, **root=UUID=**..., **root=LABEL=**..., **root=PARTUUID=**..., **root=PARTLABEL=**...
: The root file system. **blkid** shows the identifiers of each partition.

**rootfstype=**TYPE, **rootflags=**OPTIONS
: The file system type, when it should not be guessed, and mount options. A btrfs subvolume as the root is **rootflags=subvol=@**.

**ro**, **rw**
: Mount the root read-only (the default; the system remounts it later) or read-write.

**rootwait**, **rootdelay=**SECONDS
: Wait for the root device as long as it takes, or this many seconds. The default is 10 seconds.

**init=**PATH
: The program to start in the root, instead of **/sbin/init**.

**modprobe.blacklist=**MODULE,MODULE...
: Keep these kernel modules from being loaded, in the initramfs and on the installed system. See BLACKLISTING MODULES.

**module_blacklist=**MODULE,MODULE...
: The kernel's own blacklist: it refuses to load these modules at all. See BLACKLISTING MODULES.

**rd.shell**
: Give a shell before anything is mounted.

**rd.break=premount**, **rd.break=mount**, **rd.break=pre-switch**
: Give a shell before the root is looked for, after it is found but before it is mounted, or after it is mounted and before the hand-over.

**rd.debug**
: Print every command **/init** runs.

**rd.luks.uuid=**, **rd.luks.name=**, **rd.lvm=0**, **rd.md=0**, **rd.md.degraded=**, **zfs.force**, **splash**
: Read by the hooks of cryptsetup, lvm2, mdadm, zfs and plymouth; see docs/os/initramfs.md.

Every other word is left for the installed system. Words the kernel does not take itself (**single**, and everything after **--**) reach the system's init as its arguments, and **KEY=value** words reach it as its environment.

BLACKLISTING MODULES
Sometimes a driver must not load: it hangs the machine, it takes a device another driver should have, or it is the one you are testing without. There are three ways to keep a module out, from the lightest to the most thorough.

**For one boot: modprobe.blacklist= on the kernel command line.**

Add it to the boot entry's command line in the boot loader's menu (in dklilo and GRUB, press **e** on the entry), for example to boot without the nouveau and pcspkr drivers:

```
root=PARTUUID=0a1b2c3d-02 ro rootwait modprobe.blacklist=nouveau,pcspkr
```

Separate the names with commas. Colons work as well, so **modprobe.blacklist=nouveau:pcspkr** does the same.

The initramfs honours the list: it loads its drivers with **modprobe -b**, which skips a blacklisted module, and **modprobe** reads the list from the command line whenever the kernel asks it for a module. It also writes the list to **/run/modprobe.d/kernel-cmdline-blacklist.conf**. The installed system keeps that **/run**, so its udev and modprobe go on skipping the modules after the boot.

**For every boot: modprobe.blacklist= in the boot loader's configuration.**

With dklilo, add it to the **append** line of the entry in **/boot/dklilo.conf**:

```
image = /boot/vmlinuz-7.3-FenrirOS
    label = FenrirOS
    root = PARTUUID=0a1b2c3d-02
    initrd = /boot/microcode.img
    initrd = /boot/initrd.img-7.3-FenrirOS
    append = "ro rootwait quiet modprobe.blacklist=nouveau,pcspkr"
```

Then check the file:

```
dklilo check
```

With GRUB, put it in a file of its own in **/etc/default/grub.d/**, for example **/etc/default/grub.d/blacklist.cfg**:

```
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX modprobe.blacklist=nouveau,pcspkr"
```

and write GRUB's configuration again:

```
update-grub
```

With systemd-boot, add it to **/etc/default/systemd-boot**:

```
SD_BOOT_CMDLINE="modprobe.blacklist=nouveau,pcspkr"
```

and write the boot entries again:

```
gen-systemd-boot
```

**For every boot, without the boot loader: a modprobe.d file.**

Write the names in a file in **/etc/modprobe.d/**, for example **/etc/modprobe.d/blacklist.conf**:

```
# the open source NVIDIA driver: this machine uses the other one
blacklist nouveau

# no beeps from the PC speaker
blacklist pcspkr
```

The installed system reads it at once. The initramfs has its own copy of **/etc/modprobe.d**, so write the image again for the list to apply before the root is mounted too:

```
dkinitramfs
```

**Stopping a module whoever asks: module_blacklist=.**

A blacklist only stops a module from being loaded by its name or for a device. A program that runs **modprobe nouveau** itself, or another module that needs it, still loads it. When it must never load, use the kernel's own word:

```
module_blacklist=nouveau
```

The kernel then refuses the module whatever asks for it. This is the one to use when a module crashes the machine as soon as it loads.

**What a blacklist cannot do.** A driver built into the kernel is not a module, and no blacklist stops it. In FenrirOS's kernel the common storage drivers (ahci for SATA, nvme, virtio_blk, usb-storage) are built in. **/usr/lib/modules/RELEASE/modules.builtin** lists every built-in driver.

**Checking it.** After the boot, see what the kernel was given, what the initramfs passed on, and whether the module is loaded:

```
cat /proc/cmdline
cat /run/modprobe.d/kernel-cmdline-blacklist.conf
lsmod | grep nouveau
```

The last command prints nothing when the module is not loaded.

THE RECOVERY SHELL
When the root cannot be found or mounted, **/init** says why and starts a shell on the console. It never hangs silently. The shell is **dash**, with the programs listed in **/usr/lib/dkinitramfs/programs**. These are the usual steps:

```
lsblk -f                      # which disks and file systems the kernel sees
dmesg | tail -n 30            # what the kernel said about them
modprobe vmw_pvscsi           # load a driver by hand
mount /dev/sda2 /newroot      # mount the root yourself
exit                          # init boots what is on /newroot
```

When you **exit** without mounting anything, **/init** tries again from the start. **reboot** and **poweroff** work in this shell too.

HOOKS
Packages and administrators extend the image with hooks: small scripts in the directories below. **dkinitramfs** copies them in and **/init** runs them.

**pre-mount.d**
: Run before the root is looked for: unlock an encrypted disk, assemble a RAID array, activate volume groups.

**post-mount.d**
: Run after the root is mounted on **/newroot**, before the hand-over: load the SELinux policy, keep the splash screen running.

**build.d**
: Run by **dkinitramfs** itself while the image is made, to add files.

Hooks are read from **/usr/lib/dkinitramfs/hooks/** (installed by packages) and from **/etc/dkinitramfs/hooks/** (yours), in the order of their file names.

**Hooks in sh.** A hook whose name does not end in **.dksh** is a shell script. It runs in its own process with these variables set: **$root** (the **root=** word), **$dev** (the device found, in a post-mount hook), **$rwmode**, **$rootfstype**, **$rootflags** and **$quiet**. It can call **say** and **info** to print a message, and **load_devices** to load the storage drivers. A post-mount hook that prints which device was booted:

```
# /etc/dkinitramfs/hooks/post-mount.d/80-say-device
say "booted from $dev ($rwmode)"
```

**Hooks in dksh.** A hook named **NAME.dksh** becomes part of **/init**. It is read once, when **/init** starts, and hands **/init** the functions to call at each step. **onPreMount** and **onPostMount** take a function to run at those points. **onWaitRoot** takes one to call every second while the root is missing (with the seconds waited). **claimRoot** lets the hook find and mount the root itself, as the ZFS hook does. The hook can read **root**, **rootDev**, **rwMode**, **rootFlags**, **rootFsType**, **quiet** and **cmdline** (the kernel's words, as a list), and call **say**, **info**, **emergency**, **loadDevices**, **isBlockDevice**, **isCharDevice** and **isExecutable**. All hooks share one scope, so start the names a hook declares with its own name. A pre-mount hook that waits for a slow USB disk and says so:

```
# /etc/dkinitramfs/hooks/pre-mount.d/50-slowdisk.dksh
fn slowdiskWait(seconds) {
	if (seconds == 5) {
		say("still waiting for the USB disk; is it plugged in?")
	}
}

onWaitRoot(slowdiskWait)
```

**Programs a hook needs.** A line **#needs: /path/to/program** in a pre-mount or post-mount hook makes **dkinitramfs** copy that program in, with its libraries. When the program is not installed, no image is written, so the problem shows now and not at the next boot.

**Build hooks.** A build hook in sh can call **add_file PATH [AS]** and **add_binary PATH**. One in dksh calls **addFile(PATH, AS)**, **addBinary(PATH)** and **addProgram(PATH)**. Both can read **ROOT** (the system the image is for) and **R** (the image being made), and both can call **say** and **die**. A build hook that puts a key file into the image:

```
# /etc/dkinitramfs/hooks/build.d/50-keyfile.dksh
if (isFile("${ROOT}/etc/keys/data.key")) {
	addFile("/etc/keys/data.key")
}
```

A hook that fails is reported, and the boot goes on without it. A failing build hook stops **dkinitramfs**, and no image is written.

FILES
**/boot/initrd.img-SUFFIX**
: The image.

**/usr/lib/dkinitramfs/init**
: The image's **/init**.

**/usr/lib/dkinitramfs/programs**, **/etc/dkinitramfs/programs.d/**
: The programs for the recovery shell, one name per line. Add your own in a file of any name in **programs.d**.

**/usr/lib/dkinitramfs/hooks/**, **/etc/dkinitramfs/hooks/**
: Hooks; see HOOKS.

**/usr/lib/dkinitramfs/modules.d/**, **/etc/dkinitramfs/modules.d/**
: Further kernel modules to take, one name per line (ZFS names its own here). A kernel that lacks one (it is not the kernel that package was built for) gets its initramfs without it, with a warning.

**/etc/dkinitramfs/config**
: **MODULES=host** or **MODULES=all**.

**/etc/modprobe.d/**, **/usr/lib/modprobe.d/**
: modprobe's settings, copied into the image (see BLACKLISTING MODULES).

**/run/modprobe.d/kernel-cmdline-blacklist.conf**
: Written by **/init** at boot from **modprobe.blacklist=**.

ENVIRONMENT
**SOURCE_DATE_EPOCH**
: The time, in seconds since 1970, given to every file in the image. The default is 0. With the same value and the same inputs, the image is the same.

**TMPDIR**
: Where the image is put together. The default is **/tmp**.

**DKINITRAMFS_SYS**, **DKINITRAMFS_PROC**
: With **--modules host**: read the machine's devices and modules from these directories instead of **/sys** and **/proc**.

EXIT STATUS
**0**
: The image was written (or, with **--list**, listed).

**1**
: No image was written. The message says why: a missing program or module, a dksh that is too old, a hook that failed.

**2**
: A wrong option.

EXAMPLES
Write the image for the running kernel again, after changing **/etc/modprobe.d** or a hook:

```
dkinitramfs --verbose
```

Write the image for a kernel that is installed but not running:

```
dkinitramfs --release 7.3.9-FenrirOS --name 7.3-FenrirOS
```

Repair a system from a live ISO, with its root mounted on **/mnt** and **/boot** on **/mnt/boot**:

```
dkinitramfs --root /mnt --verbose
```

See whether a program you added to **programs.d** is in the image:

```
dkinitramfs --list | grep bin/btrfs
```

SEE ALSO
modprobe(8), modprobe.d(5), dklilo(8), dksh(1), kernel-keep(8), docs/os/initramfs.md and docs/initramfs.md in the dkbuild repository
