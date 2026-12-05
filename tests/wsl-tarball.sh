#!/bin/sh
# Turn the tar.zst of `dkbuild image images/wsl.toml` (or wsl-dkde-devel.toml) into a .tar.gz for `wsl --import` (docs/os/wsl2.md):
# checks that wsl-setup's /etc/wsl.conf is in it and compresses with gzip, which every WSL2 version reads.
#   tests/wsl-tarball.sh out/wsl/wsl.tar.zst OUTDIR
set -eu
src=${1:?usage: tests/wsl-tarball.sh IMAGE.tar.zst OUTDIR}
outdir=${2:?usage: tests/wsl-tarball.sh IMAGE.tar.zst OUTDIR}
name=$(basename "$src" .tar.zst)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$outdir"
zstd -dc "$src" > "$work/rootfs.tar"
# /etc/wsl.conf and the first-login user setup come from the wsl-setup package
tar -tf "$work/rootfs.tar" | grep -q '^\(\./\)\?etc/wsl.conf$' || { echo "wsl-tarball: no /etc/wsl.conf in the image (is wsl-setup in its packages?)" >&2; exit 1; }
gzip -6 -c "$work/rootfs.tar" > "$outdir/fenriros-$name.tar.gz"
( cd "$outdir" && sha256sum "fenriros-$name.tar.gz" > "fenriros-$name.tar.gz.sha256" )
ls -lh "$outdir/fenriros-$name.tar.gz"
