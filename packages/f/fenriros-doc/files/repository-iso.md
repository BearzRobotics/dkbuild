# Packages without a network: the repository ISO

An installed FenrirOS has no package repository configured, and there is no repository server yet (updating.md). Packages reach a machine from a
**repository ISO** (or a set of them): every package of the distribution, signed, on a disc image or a USB stick. It is how a machine without a
network, or on a network that cannot reach the build computer, installs and updates software.

## Using one

You need the disc, or the stick it was written to. As root:

```sh
mkdir -p /mnt/repo
mount -o ro,loop /path/to/fenriros-repo.iso /mnt/repo      # an ISO file
# for a real disc or stick:  mount -o ro /dev/sr0 /mnt/repo   (or the stick's partition)
echo /mnt/repo/data/apks/x86_64/Packages.adb >> /etc/apk/repositories
apk update
apk add NAME
```

When the repository is spread over several discs, each has an `import.sh` that copies one set into a single directory; mount a disc and run it. It
checks the signed `MANIFEST` of each disc against the keys in `/etc/apk/keys`. A machine that does not have the repository's key yet needs a copy you
trust (not the one on the disc itself) in a directory named in `DKBUILD_TRUSTED_KEYS`. In a directory filled by `import.sh` the repository is under
`apks/` instead of `data/apks/`.

A newer disc and `apk upgrade` bring updates. Packages are checked against the key in `/etc/apk/keys` whatever they come from. After a kernel
or `dkinitramfs` upgrade see kernels.md and initramfs.md (the new initramfs is made by `kernel-keep`).

The live images have a commented-out `#@cdrom` line in `/etc/apk/repositories`: mount the disc at `/mnt/cdrom`, remove the `#`, run `apk update`;
with the tag, packages are added as `apk add NAME@cdrom`. (An image made before 2026-11-26 has the line without `data/`: add it.)

## Making one (on the build computer)

`dkbuild discs images/repo.toml` writes the disc images from the repository `dkbuild` built (`out/`). The private signing key is not on any disc; the discs
carry the signed index and the public key. See `SPEC.md` in the dkbuild repository for the options of the image file.

## Checked

Not run in the writing of this page (2026-12-09): the commands are those of `docs/install.md` in the dkbuild repository, which were last tried on a
test machine with a repository ISO set in November. The live images themselves carry no repository (`iso_repo`, listing packages on the install ISO,
is not implemented).
