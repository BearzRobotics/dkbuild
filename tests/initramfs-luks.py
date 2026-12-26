#!/usr/bin/env python3
"""An encrypted root against a real kernel: the initramfs with cryptsetup-initramfs's hook, booted in QEMU, the passphrase typed on the serial console.

    python3 -I tests/initramfs-luks.py ISO

The kernel, modules and programs come from a built live ISO; the generator, init and the hook (packages/c/cryptsetup/files/luks-hook.dksh)
from this tree; cryptsetup.static from the newest cryptsetup-initramfs in repo/. The encrypted disk is made without root: the same static
cryptsetup encrypts a small ext4 image in place. Needs KVM, qemu-system-x86_64, xorriso, unsquashfs, mke2fs, zstd, and dksh
0.16.0-alpha.9 or newer (DKSH=PATH), which runs the generator and goes into the image. Work files: work/initramfs-luks/. Exit status: 0 passed, 1 a check failed, 2 could not run.
"""
import glob, os, shutil, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = f"{ROOT}/work/initramfs-luks"
PASSPHRASE = "test passphrase 1"
LUKS_UUID = "0f0f0f0f-1111-2222-3333-444444444444"
failures = 0


def run(*argv, **kw):
    return subprocess.run(argv, check=True, capture_output=True, **kw)


def check(good, what, log=None):
    global failures
    print(("ok    " if good else "FAIL  ") + what, flush=True)
    if not good:
        failures += 1
        if log:
            print(open(log, errors="replace").read()[-1500:])


def newest(pattern):
    found = sorted(glob.glob(pattern), key=os.path.getmtime)
    if not found:
        sys.exit(f"nothing matches {pattern}")
    return found[-1]


def apk_extract(package, dest):
    os.makedirs(dest, exist_ok=True)
    r = "/mnt/dkbuild/rootfs/dkrescue"
    run(f"{r}/usr/lib/libc.so", "--library-path", f"{r}/usr/lib", f"{r}/usr/bin/apk", "extract", "--allow-untrusted", "--destination", dest, package)


def boot(name, append, dialogue):
    """Boot with the disk; for each (wait for, then type) pair of the dialogue. Returns the serial log's path."""
    log, pipe = f"{W}/{name}.log", f"{W}/{name}.serial"
    os.mkfifo(pipe + ".in")
    os.mkfifo(pipe + ".out")
    open(log, "wb").close()
    reader = subprocess.Popen(["sh", "-c", 'exec cat "$1" >>"$2"', "sh", pipe + ".out", log])
    fd = os.open(pipe + ".in", os.O_RDWR)
    q = subprocess.Popen(["qemu-system-x86_64", "-accel", "kvm", "-cpu", "host", "-m", "2048", "-display", "none", "-monitor", "none", "-no-reboot",
                          "-serial", f"pipe:{pipe}", "-kernel", f"{W}/vmlinuz", "-initrd", f"{W}/initrd.img",
                          "-append", f"console=ttyS0 panic=-1 {append}", "-drive", f"file={W}/disk.img,if=virtio,format=raw,snapshot=on"],
                         stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
    seen = 0

    def wait(text, seconds=90):
        nonlocal seen
        for _ in range(seconds * 5):
            data = open(log, "rb").read()
            at = data.find(text.encode(), seen)
            if at >= 0:
                seen = at + len(text)
                return True
            if q.poll() is not None:
                return False
            time.sleep(0.2)
        return False

    for expect, answer in dialogue:
        if not wait(expect):
            break
        time.sleep(1)
        os.write(fd, (answer + "\r").encode())
    for _ in range(300):
        if q.poll() is not None:
            break
        if not dialogue:
            break
        time.sleep(0.2)
    if q.poll() is None:
        q.kill()
    q.wait()
    time.sleep(0.5)
    reader.kill()
    os.close(fd)
    return log


def text(log):
    return open(log, errors="replace").read()


def main():
    if len(sys.argv) != 2 or not os.path.isfile(sys.argv[1]):
        print(__doc__, file=sys.stderr)
        return 2
    iso = os.path.abspath(sys.argv[1])
    shutil.rmtree(W, ignore_errors=True)
    os.makedirs(f"{W}/tiny/sbin")
    run("xorriso", "-osirrox", "on", "-indev", iso, "-extract", "/live/rootfs.sfs", f"{W}/rootfs.sfs", "-extract", "/boot/vmlinuz", f"{W}/vmlinuz")
    os.chmod(f"{W}/rootfs.sfs", 0o600)
    os.chmod(f"{W}/vmlinuz", 0o600)
    run("unsquashfs", "-no-xattrs", "-q", "-f", "-d", f"{W}/root", f"{W}/rootfs.sfs", "usr/lib", "usr/bin", "usr/sbin", "usr/share/keymaps", "usr/share/terminfo")
    run("chmod", "-R", "u+rwX", f"{W}/root")
    release = os.listdir(f"{W}/root/usr/lib/modules")[0]
    apk_extract(newest(f"{ROOT}/repo/x86_64/cryptsetup-initramfs-*.apk"), f"{W}/pkg")
    shutil.rmtree(f"{W}/root/usr/lib/dkinitramfs", ignore_errors=True)   # only the hooks under test
    shutil.copytree(f"{W}/pkg/usr/sbin", f"{W}/root/usr/sbin", dirs_exist_ok=True)
    shutil.copytree(f"{W}/pkg/usr/lib/dkinitramfs", f"{W}/root/usr/lib/dkinitramfs", dirs_exist_ok=True)
    files = f"{ROOT}/packages/d/dkinitramfs/files"
    for f in ("init", "programs"):
        shutil.copy(f"{files}/{f}", f"{W}/root/usr/lib/dkinitramfs/{f}")
    # the hook from this tree (the package's may be older), and a dksh that runs the generator and /init (the ISO's may be older)
    for old in glob.glob(f"{W}/root/usr/lib/dkinitramfs/hooks/pre-mount.d/30-luks*"):
        os.remove(old)
    shutil.copy(f"{ROOT}/packages/c/cryptsetup/files/luks-hook.dksh", f"{W}/root/usr/lib/dkinitramfs/hooks/pre-mount.d/30-luks.dksh")
    dksh = shutil.which(os.environ.get("DKSH", "dksh"))
    if dksh is None or subprocess.run([dksh, "-c", 'sys.requires("0.16.0-alpha.9")'], capture_output=True).returncode != 0:
        print("needs dksh 0.16.0-alpha.9 or newer (DKSH=PATH)", file=sys.stderr)
        return 2
    shutil.copy(dksh, f"{W}/root/usr/bin/dksh")
    run(dksh, f"{files}/dkinitramfs", "--root", f"{W}/root", "--release", release, "--name", "test", "--output", f"{W}/initrd.img")
    check(True, f"dkinitramfs wrote an image with the hook ({os.path.getsize(f'{W}/initrd.img') >> 20} MiB)")

    # a root whose init says it ran, in a file system that is then encrypted in place
    for d in ("bin", "dev", "proc", "sys", "run"):
        os.makedirs(f"{W}/tiny/{d}")
    shutil.copy(f"{W}/root/usr/bin/dash", f"{W}/tiny/bin/sh")  # both static
    shutil.copy(f"{W}/root/usr/bin/mount", f"{W}/tiny/bin/mount")
    with open(f"{W}/tiny/sbin/init", "w") as f:
        f.write('#!/bin/sh\n/bin/mount -t proc proc /proc\nroot=\nwhile read -r line; do case $line in *" / "*) root=$line ;; esac; done < /proc/mounts\necho "DKTEST-INIT-OK $root"\necho o > /proc/sysrq-trigger\nread -r _ < /dev/console\n')
    os.chmod(f"{W}/tiny/sbin/init", 0o755)
    run("mke2fs", "-q", "-t", "ext4", "-d", f"{W}/tiny", f"{W}/disk.img", "64M")
    with open(f"{W}/disk.img", "r+b") as f:
        f.truncate(96 << 20)
    crypt = f"{W}/pkg/usr/sbin/cryptsetup.static"
    # --key-file - with no newline is how the installer sets it; the boot prompt takes a typed line without one
    run(crypt, "reencrypt", "--encrypt", "--type", "luks2", "--batch-mode", "--disable-locks", "--reduce-device-size", "32M", "--uuid", LUKS_UUID,
        "--pbkdf", "argon2id", "--pbkdf-memory", "65536", "--pbkdf-force-iterations", "4", "--key-file", "-", f"{W}/disk.img", input=PASSPHRASE.encode(), cwd=W)   # its temporary header goes to the current directory
    check(run(crypt, "luksUUID", f"{W}/disk.img").stdout.decode().strip() == LUKS_UUID, "an encrypted ext4 disk made")

    args = f"rd.luks.uuid={LUKS_UUID} root=/dev/mapper/luks-{LUKS_UUID} rootwait"
    ask = "Enter passphrase"
    log = boot("right", args, [(ask, PASSPHRASE)])
    check("DKTEST-INIT-OK /dev/mapper/luks-" in text(log), "the right passphrase boots the encrypted root", log)
    log = boot("second-try", args, [(ask, "wrong"), (ask, PASSPHRASE)])
    check("DKTEST-INIT-OK" in text(log), "a wrong passphrase is asked again", log)
    log = boot("three-wrong", args, [(ask, "a"), (ask, "b"), (ask, "c"), ("a shell follows", "poweroff -f")])
    check("could not open" in text(log) and "DKTEST-INIT-OK" not in text(log), "three wrong ones give a shell that says why", log)
    log = boot("name", f"rd.luks.name={LUKS_UUID}=cryptroot root=/dev/mapper/cryptroot rootwait", [(ask, PASSPHRASE)])
    check("DKTEST-INIT-OK /dev/mapper/cryptroot" in text(log), "rd.luks.name= chooses the name", log)

    print(f"{failures} check(s) failed" if failures else "all passed")
    return 1 if failures else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except subprocess.CalledProcessError as e:
        print(f"could not run: {' '.join(map(str, e.cmd))}\n{e.stderr.decode(errors='replace')}", file=sys.stderr)
        sys.exit(2)
