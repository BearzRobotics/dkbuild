#!/bin/sh
# Turn the tar.zst of `dkbuild image images/wsl.toml` (or wsl-dkde-devel.toml) into a .tar.gz for `wsl --import` (docs/os/wsl2.md):
# adds /etc/wsl.conf (no systemd, the default user, no Windows PATH in the way) and compresses with gzip, which every WSL2 version reads.
#   tests/wsl-tarball.sh out/wsl/wsl.tar.zst OUTDIR
set -eu
src=${1:?usage: tests/wsl-tarball.sh IMAGE.tar.zst OUTDIR}
outdir=${2:?usage: tests/wsl-tarball.sh IMAGE.tar.zst OUTDIR}
name=$(basename "$src" .tar.zst)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$outdir" "$work/etc"
cat > "$work/etc/wsl.conf" <<'EOF'
# FenrirOS on WSL2: WSL starts no init (no dinit services run); it starts the shell of the default user.
[boot]
systemd=false

[user]
default=fenrir

[network]
generateResolvConf=true

[interop]
enabled=true
appendWindowsPath=false
EOF
zstd -dc "$src" > "$work/rootfs.tar"
tar --append -f "$work/rootfs.tar" --owner=0 --group=0 --numeric-owner -C "$work" etc/wsl.conf
gzip -6 -c "$work/rootfs.tar" > "$outdir/fenriros-$name.tar.gz"
( cd "$outdir" && sha256sum "fenriros-$name.tar.gz" > "fenriros-$name.tar.gz.sha256" )
ls -lh "$outdir/fenriros-$name.tar.gz"
