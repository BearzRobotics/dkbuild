# bcachefs-tools

bcachefs-tools: userspace tools for bcachefs (`bcachefs format|mount|fsck|
device|subvolume ...`, mkfs/fsck/mount.bcachefs, the FUSE implementation
`mount.fuse.bcachefs`). Written for this tree from the 1.39.7 tag archive.
UNVERIFIED: not built here; needs a first run to find musl problems
(Alpine packages it, so none is expected beyond dependency detection).
Rust crates come from cargodeps (the repository's Cargo.lock);
bindgen (bch_bindgen) needs libclang (llvm, LIBCLANG_PATH). The C side finds
blkid, uuid, liburcu, libsodium, zlib, lz4, zstd, libudev and libkeyutils with
pkg-config, and links libaio and libunwind. libunwind is LLVM's (llvm ships
it, but no libunwind.pc): the recipe writes a small .pc in a scratch directory
on PKG_CONFIG_PATH. Without the git repository the Makefile would ask
`cargo metadata | jq` for the version; a .version file with 1.39.7 stands in.
Install: PREFIX=/usr and ROOT_SBINDIR=/usr/bin (upstream puts the programs
in /sbin, which is a link to usr/sbin here, and the packaging policy needs
/usr). The mkfs/fsck/mount helper links are upstream's. install also puts
the DKMS source of the kernel module in /usr/src/bcachefs-1.39.7 (bcachefs is
not in the mainline kernel since 6.18; with dkms and linux-devel the module is
built from it; nothing is built or loaded by the package). The systemd unit and generator
are not installed (no systemd .pc in this tree: the Makefile skips them); the
initramfs-tools hook and the dracut module are packaged as upstream installs them
(data files, inert).

- 2026-12-25: 1.39.7 -> 1.40.2 (upstream minor release; the pre-rebuild update
  batch).
- 2026-12-30: setup removed. 1.40.2 moved the userspace kernel shims to Rust
  (`os/linux_user`); the C files with the `KERNEL_VERSION(7, 3, 0)` checks the
  setup moved past 7.3.x (the `bi_offset` workaround) are gone, so the sed got
  no files and setup stopped with "sed: no input files". The `.version` file
  is no longer read either: without `.git` the Makefile runs
  `cargo metadata | jq` for VERSION, which names the DKMS tree
  (`/usr/src/bcachefs-VERSION`); there is no jq in the build root, so build
  and install pass `VERSION=$version` to make instead. Not built.
