# Dual boot with Windows

FenrirOS installs beside Windows and the boot menu offers both. This is for UEFI computers with a GPT disk, which is every PC sold with Windows 8 or later.

## Before you start (in Windows)

1. **Back up** anything you cannot lose.
2. **Save the BitLocker recovery key** if the drive is encrypted (Settings > Privacy & security > Device encryption). Changing the boot setup can make
   Windows ask for it.
3. **Turn off Fast Startup** (Control Panel > Power Options > Choose what the power buttons do). With it on, Windows is only half shut down and its disk
   must not be written to.
4. **Turn off Secure Boot** in the firmware settings. FenrirOS does not start with it on.

## Make room

**In Windows (recommended):** Disk Management, right-click the Windows drive, Shrink Volume. Leave the new space unallocated. 50 GiB is a comfortable
minimum for a desktop.

**In the installer:** "Shrink Windows to make room" does the same. It refuses a hibernated, not cleanly shut down or BitLocker volume, and it never
repairs a Windows file system. Have a backup first.

Do **not** shrink a Windows partition with `cfdisk`'s Resize: it changes only the partition table, and Windows is left with a file system larger than its
partition. The installer detects this and stops.

## Install

Boot the live ISO, run `sudo dkinstall` and pick one of:

| Choice | What it does |
|---|---|
| Install into the unused space | adds one partition; shares the existing EFI System Partition without formatting it |
| Shrink Windows to make room | shrinks first, then the same |
| Use the existing partitions | you choose partitions made earlier; do not format the EFI System Partition |
| A second disk | choose that disk; Windows stays where it is |

The installer asks you to type `erase windows` before it will erase anything of Windows. If you are not meaning to, stop there.

## The boot menu

The installer adds a Windows entry when it finds Windows. To add one later, put this in `/boot/dklilo.conf` and run `dklilo check`:

```
other = windows
    label = Windows
```

`windows` finds Windows Boot Manager on any disk. With GRUB, os-prober adds Windows when you run `update-grub`. systemd-boot lists Windows by itself only
when both are on the same EFI System Partition.

The firmware's own boot menu (often F12, F11, F8 or Esc at power on) can always start Windows directly. A big Windows update may put Windows first again;
move FenrirOS back in the firmware settings, or with `efibootmgr -o`.

## The clock

Windows keeps the hardware clock in local time and Linux in UTC, so each can show the other's time shifted by your time zone. Make them agree in **one** of
two ways, not both.

### Option 1: Windows uses UTC (recommended)

In an Administrator prompt:

```
reg add "HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f
```

### Option 2: FenrirOS uses local time

Leave Windows as it is. In FenrirOS, first check that the time zone and the time shown by `date` are right, then as root:

```sh
mkdir -p /var/lib/hwclock
hwclock --systohc --localtime
```

This writes the current time to the hardware clock as local time and records the choice in `/var/lib/hwclock/adjtime`, which FenrirOS reads at every boot.
To go back to UTC: `hwclock --systohc --utc`.

UTC is the safer choice. With local time the hardware clock is wrong by an hour after a daylight saving change until one of the two systems corrects it,
and if both correct it, it can end up two hours out. This option also needs `/var` on the root partition: the clock is read before other partitions are
mounted.

## Reading the Windows drive

The installer can add NTFS partitions to `/etc/fstab` on its "other drives" screen. By hand:

```sh
mkdir -p /mnt/windows
mount -t ntfs3 /dev/sda3 /mnt/windows
```
