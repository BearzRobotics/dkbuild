#!/bin/sh
# dkinitramfs with the storage hooks: roots on software RAID, LVM, LVM on RAID and btrfs, and the --modules host image.
# The kernel, modules and programs come from a built live ISO; generator, init and hooks from this tree. No root needed: each
# kind of root is created inside a VM by a throwaway pre-mount hook, then booted with the image a user would have.
#
#   sh tests/initramfs-storage.sh ISO
#
# Needs xorriso, unsquashfs, qemu-system-x86_64, and dksh 0.16.0-alpha.9 or newer (DKSH=PATH for another one): it runs the generator
# and goes into the image in place of the ISO's own, which may be older. KVM is used when /dev/kvm is usable.
set -u
iso=${1:?usage: initramfs-storage.sh ISO}
cd "$(dirname "$0")/.." || exit 1
[ -f "$iso" ] || { echo "no ISO: $iso" >&2; exit 2; }
W=work/initramfs-storage
rm -rf "$W"; mkdir -p "$W"
fail=0
ok() { echo "ok    $*"; }
bad() { echo "FAIL  $*"; fail=$((fail + 1)); }
GEN=packages/d/dkinitramfs/files/dkinitramfs
DKSH=$(command -v "${DKSH:-dksh}")
if [ -z "$DKSH" ] || ! "$DKSH" -c 'sys.requires("0.16.0-alpha.9")' > /dev/null 2>&1; then echo "needs dksh 0.16.0-alpha.9 or newer (DKSH=PATH)" >&2; exit 2; fi

xorriso -osirrox on -indev "$iso" -extract /live/rootfs.sfs "$W/rootfs.sfs" -extract /boot/vmlinuz "$W/vmlinuz" > /dev/null 2>&1
[ -s "$W/rootfs.sfs" ] && [ -s "$W/vmlinuz" ] || { echo "the ISO lacks live/rootfs.sfs or boot/vmlinuz" >&2; exit 2; }
chmod u+rw "$W/rootfs.sfs" "$W/vmlinuz"
unsquashfs -no-xattrs -q -f -d "$W/root" "$W/rootfs.sfs" usr/lib usr/bin usr/sbin usr/share/keymaps usr/share/terminfo > /dev/null 2>&1
chmod -R u+rwX "$W/root"
release=$(ls "$W/root/usr/lib/modules" | head -n 1)
cp "$DKSH" "$W/root/usr/bin/dksh"
H=$W/root/usr/lib/dkinitramfs
rm -rf "$H"; mkdir -p "$H/hooks/pre-mount.d" "$H/hooks/build.d"
cp packages/d/dkinitramfs/files/init packages/d/dkinitramfs/files/programs "$H/"
export SOURCE_DATE_EPOCH=1700000000
gen() { # OUTPUT [OPTIONS...]
    out=$1; shift
    "$DKSH" "$GEN" --root "$W/root" --release "$release" --output "$out" "$@" 2> "$W/gen.err" || { bad "dkinitramfs: $(cat "$W/gen.err")"; exit 1; }
}

mkdir -p "$W/tiny/bin" "$W/tiny/sbin" "$W/tiny/dev" "$W/tiny/proc" "$W/tiny/sys" "$W/tiny/run" "$W/tiny/etc"
cp "$W/root/usr/bin/dash" "$W/tiny/bin/sh"
cp "$W/root/usr/bin/mount" "$W/tiny/bin/mount"   # both static
cat > "$W/tiny/sbin/init" <<'INIT'
#!/bin/sh
/bin/mount -t proc proc /proc
read -r cmdline < /proc/cmdline
echo "DKTEST-INIT-OK $cmdline"
echo o > /proc/sysrq-trigger
read -r _ < /dev/console
INIT
chmod 755 "$W/tiny/sbin/init"

accel="-accel tcg"; [ -r /dev/kvm ] && [ -w /dev/kvm ] && accel="-accel kvm -cpu host"
# run NAME INITRD 'KERNEL-APPEND' DISK...: the serial log is $W/NAME.log
run() {
    name=$1; initrd=$2; append=$3; shift 3
    drives=
    for d in "$@"; do drives="$drives -drive file=$d,if=virtio,format=raw"; done
    # shellcheck disable=SC2086
    timeout 90 qemu-system-x86_64 $accel -m 1024 -display none -monitor none -no-reboot -serial "file:$W/$name.log" \
        -kernel "$W/vmlinuz" -initrd "$initrd" -append "console=ttyS0 panic=-1 $append" $drives > /dev/null 2>&1
    return 0
}
expect() { # NAME PATTERN WHAT
    if grep -aq -- "$2" "$W/$1.log"; then ok "$3"; else bad "$3 (see $W/$1.log)"; tail -n 8 "$W/$1.log" | sed 's/^/        /'; fi
}
disk() { rm -f "$1"; truncate -s 400M "$1"; }

# make_root NAME SCRIPT DISK...: boot an image whose pre-mount hook runs SCRIPT (it puts a root on the disks) and powers off
make_root() {
    mk=$1; script=$2; shift 2
    mkdir -p "$W/root/etc/dkinitramfs/hooks/pre-mount.d" "$W/root/etc/dkinitramfs/programs.d" "$W/root/etc/dkinitramfs/hooks/build.d"
    printf 'mke2fs\nmkfs.ext4\nmkfs.btrfs\nmdadm\nlvm\nbtrfs\n' > "$W/root/etc/dkinitramfs/programs.d/test"
    printf 'cp -a "%s" "$R/tiny"\n' "$(pwd)/$W/tiny" > "$W/root/etc/dkinitramfs/hooks/build.d/test"
    {
        echo 'load_devices; sleep 2; set -ex; mkdir -p /mnt /run/mdadm'
        echo "$script"
        echo 'sync; echo DKTEST-MADE; poweroff'
    } > "$W/root/etc/dkinitramfs/hooks/pre-mount.d/99-make"
    gen "$W/make.img"
    run "make-$mk" "$W/make.img" "root=/dev/none" "$@"
    rm -rf "$W/root/etc/dkinitramfs"
    expect "make-$mk" "^DKTEST-MADE" "$mk: the test root was made"
}
hooks() { # install the hooks as the packages do
    cp packages/m/mdadm/files/initramfs-hook.dksh "$H/hooks/pre-mount.d/20-mdadm.dksh"
    cp packages/m/mdadm/files/initramfs-build.dksh "$H/hooks/build.d/20-mdadm.dksh"
    cp packages/l/lvm2/files/initramfs-hook.dksh "$H/hooks/pre-mount.d/40-lvm.dksh"
    cp packages/b/btrfs-progs/files/initramfs-hook.dksh "$H/hooks/pre-mount.d/40-btrfs.dksh"
}
copy_to() { echo "mount $1 /mnt; cp -a /tiny/. /mnt/; umount /mnt"; }

a=$W/a.img b=$W/b.img
disk "$a"; disk "$b"
make_root raid1 "mdadm --create /dev/md0 --run --level=1 --raid-devices=2 /dev/vda /dev/vdb; mke2fs -q -t ext4 -L onraid /dev/md0; $(copy_to /dev/md0); mdadm --stop /dev/md0" "$a" "$b"
hooks; gen "$W/all.img"
run raid1 "$W/all.img" "root=LABEL=onraid" "$a" "$b"; expect raid1 DKTEST-INIT-OK "root on RAID 1"
cp "$a" "$W/a-copy.img"
run raid1-degraded "$W/all.img" "root=LABEL=onraid rootdelay=30" "$W/a-copy.img"; expect raid1-degraded DKTEST-INIT-OK "root on RAID 1 with one disk missing"
rm -f "$H/hooks/pre-mount.d/"* "$H/hooks/build.d/"*

disk "$a"; disk "$b"
make_root lvm "lvm pvcreate /dev/vda /dev/vdb; lvm vgcreate dkvg /dev/vda /dev/vdb; lvm lvcreate -y -L 600M -n root dkvg; lvm vgmknodes; mke2fs -q -t ext4 -L onlvm /dev/dkvg/root; $(copy_to /dev/dkvg/root); lvm vgchange -an dkvg" "$a" "$b"
hooks; gen "$W/all.img"
run lvm "$W/all.img" "root=/dev/dkvg/root" "$a" "$b"; expect lvm DKTEST-INIT-OK "root=/dev/VG/LV over two disks"
run lvm-mapper "$W/all.img" "root=/dev/mapper/dkvg-root" "$a" "$b"; expect lvm-mapper DKTEST-INIT-OK "root=/dev/mapper/VG-LV"
rm -f "$H/hooks/pre-mount.d/"* "$H/hooks/build.d/"*

disk "$a"; disk "$b"
make_root lvm-on-raid "mdadm --create /dev/md0 --run --level=1 --raid-devices=2 /dev/vda /dev/vdb; lvm pvcreate /dev/md0; lvm vgcreate dkvg /dev/md0; lvm lvcreate -y -L 200M -n root dkvg; lvm vgmknodes; mke2fs -q -t ext4 -L stacked /dev/dkvg/root; $(copy_to /dev/dkvg/root); lvm vgchange -an dkvg; mdadm --stop /dev/md0" "$a" "$b"
hooks; gen "$W/all.img"
run lvm-on-raid "$W/all.img" "root=LABEL=stacked" "$a" "$b"; expect lvm-on-raid DKTEST-INIT-OK "root on LVM on RAID 1"
rm -f "$H/hooks/pre-mount.d/"* "$H/hooks/build.d/"*

disk "$a"; disk "$b"
make_root btrfs "mkfs.btrfs -q -L onbtrfs -d raid1 -m raid1 /dev/vda /dev/vdb; btrfs device scan; mount /dev/vda /mnt; btrfs subvolume create /mnt/@; cp -a /tiny/. /mnt/@/; umount /mnt" "$a" "$b"
hooks; gen "$W/all.img"
run btrfs "$W/all.img" "root=LABEL=onbtrfs rootflags=subvol=@" "$a" "$b"; expect btrfs DKTEST-INIT-OK "root on a btrfs subvolume over two disks"

echo "== --modules host"
# a machine with a virtio disk and an ext4 root, described the way /sys and /proc describe it
mkdir -p "$W/sys/devices/virtio0" "$W/proc"
echo 'virtio:d00000002v00001AF4' > "$W/sys/devices/virtio0/modalias"
echo 'raid1 49152 0 - Live 0x0' > "$W/proc/modules"
echo '/dev/vda / ext4 rw 0 0' > "$W/proc/mounts"
DKINITRAMFS_SYS=$W/sys DKINITRAMFS_PROC=$W/proc "$DKSH" "$GEN" --root "$W/root" --release "$release" --modules host --output "$W/host.img" 2> "$W/gen.err" || bad "--modules host: $(cat "$W/gen.err")"
all_size=$(wc -c < "$W/all.img"); host_size=$(wc -c < "$W/host.img")
[ "$host_size" -lt "$all_size" ] && ok "--modules host is smaller ($host_size bytes, all: $all_size)" || bad "--modules host is not smaller ($host_size, all: $all_size)"
for m in a b; do eval "disk \$$m"; done
make_root plain "mke2fs -q -t ext4 -L plain /dev/vda; $(copy_to /dev/vda)" "$a"
run host "$W/host.img" "root=LABEL=plain" "$a"; expect host DKTEST-INIT-OK "the host image boots the machine it was made for"
echo; [ "$fail" -eq 0 ] && echo "all storage tests passed" || echo "$fail storage test(s) FAILED"
exit "$fail"
