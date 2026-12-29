# Containers: Podman, Docker, Incus

FenrirOS does not need containers and does not push them: nothing here is installed or enabled by default, no user is added to a `docker` group, and no service starts by itself. This page is for
the people who want them anyway. Pick one tool from the table, install it, and follow its section.

**Status (2026-12-28).** Docker was tried on a test machine with SELinux enforcing: `containerd` and `dockerd` 29.9.3 started by hand as root, chose the `overlayfs`
storage driver, and `docker run hello-world` pulled and ran its image; `docker compose version` (5.7.1) and `docker buildx version` (0.39.1) answered. The dinit services, rootless Docker, Podman,
Incus and Distrobox have not been tried yet. `apk search NAME` shows what the repository has now. If a command below does not work, run `sudo dkreport` and send it with what you typed.

| You want | Use | Packages |
|---|---|---|
| Containers as an ordinary user, no daemon | **Podman** | `podman` (with crun, netavark, aardvark-dns, containers-common) |
| The `docker` command and Docker's own tools | **Docker** | `moby` (the engine), `docker-cli`, `docker-compose`, `docker-buildx`, `containerd`, `runc` |
| A whole Linux system in a container, or a virtual machine, like a small Proxmox | **Incus** | `incus`, `incus-client` |
| A Debian or Fedora shell next to your own system, with your home folder | **Distrobox** | `distrobox` (needs Podman or Docker) |
| Building images without a daemon, copying images between registries | Buildah, Skopeo | `buildah`, `skopeo` |

Flatpak (desktop applications) is a different thing: see [Flatpak](flatpak.md).

## What the kernel needs

The FenrirOS kernels are configured for containers: control groups (memory, pids, cpu, devices, freezer, BPF), all the namespaces including user namespaces, overlayfs, seccomp, and the network
pieces (bridge, veth, macvlan, VXLAN, nftables and NAT as modules). That is what the kernel's configuration file says; it was not tested with a running container. The kernel does not have block
I/O throttling (`CONFIG_BLK_DEV_THROTTLING`), so `--device-write-bps` style limits will not work. After installing a tool, `podman info` or `docker info` lists anything it finds missing.

## Podman

```sh
sudo apk add podman
```

Podman needs no daemon and runs as your own user ("rootless"). A rootless user needs a range of user and group IDs, which the system keeps in `/etc/subuid` and `/etc/subgid`:

```sh
grep $USER /etc/subuid /etc/subgid                 # already there?
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 $USER
```

Log out and in once, then:

```sh
podman run --rm -it docker.io/library/alpine sh
podman ps -a
podman images
```

Give images their full name (`docker.io/library/alpine`) so there is no question which registry answers. `podman compose` and the `docker-compose` package both work with Podman's socket; for programs that
expect Docker's socket there are two services, both shipped but not enabled: a system one (`dinitctl enable podman`) and a per-user one (`dinitctl --user enable podman`). The package
`podman-docker` adds a service (`dinitctl enable podman-docker`) that points `/run/docker.sock` at Podman's socket, so programs that expect Docker talk to Podman; use it instead of Docker, not next to it.

## Docker

```sh
sudo apk add moby docker-cli docker-compose docker-buildx
sudo dinitctl enable containerd
sudo dinitctl enable docker
```

The socket is `/run/docker.sock`, owned by root and the group `docker`. **Being in the `docker` group is the same as being root on the machine**: anyone in it can mount the whole file system into a
container. FenrirOS creates the group empty and adds nobody. If you want it anyway: `sudo usermod -aG docker $USER`, then log out and in. Otherwise use `sudo docker ...`.

Settings go in `/etc/docker/daemon.json`; none is shipped (`man dockerd`). Docker opens the ports you publish itself, in the firewall's rules: a port published with `-p` can be reachable even when
firewalld does not list it. To have Docker use nftables instead of iptables, put `{"firewall-backend": "nftables"}` in `daemon.json`. Check what is exposed with `docker ps` and `sudo nft list ruleset`.

The first start makes a network bridge, `docker0` (172.17.0.1/16). Removing the packages leaves it until the next boot; `sudo ip link del docker0` removes it at once.

### Rootless Docker

Docker can also run without root. It needs the `/etc/subuid` and `/etc/subgid` entries from the Podman section, then, as your user:

```sh
dockerd-rootless-setuptool.sh check
dinitctl --user enable docker
export DOCKER_HOST=unix://$XDG_RUNTIME_DIR/docker.sock
```

Put the `DOCKER_HOST` line in your shell's start-up file. Rootless mode has limits (ports below 1024, some network features); `man dockerd-rootless` lists them.

## Incus: system containers and virtual machines

Incus runs whole Linux systems in containers (LXC) and virtual machines (QEMU), on one machine or a cluster. It is the closest open tool to Proxmox.

```sh
sudo apk add incus incus-client
sudo dinitctl enable incus
sudo usermod -aG _incus-admin $USER        # log out and in; this group is root-equivalent, like docker
sudo incus admin init                      # asks about storage and network; the defaults are fine to start
incus launch images:alpine/edge first
incus list
incus exec first -- sh
```

Incus needs ranges in `/etc/subuid` and `/etc/subgid` for root too (`root:1000000:1000000000` in both files, as Incus's own documentation says). It uses ZFS, btrfs or LVM for storage when the
machine has them, and plain directories otherwise. Virtual machines need QEMU (`apk add qemu`) and hardware virtualisation. A 6.x Incus database is upgraded for good on first start of 7.x, so back
it up before upgrading from an older release.

## Distrobox

Distrobox makes a container that shares your home folder, your user and your display, so a program from another distribution runs next to your own:

```sh
sudo apk add podman distrobox
distrobox create --name ubuntu --image docker.io/library/ubuntu:24.04
distrobox enter ubuntu
```

Distrobox 2.0 is one program, `distrobox`; the older names (`distrobox-create`, `distrobox-enter` and so on) still work. A container made with `--root` asks for your password through `sudo`.

## Things to know

- **Nothing is enabled for you.** Services are installed in `/usr/lib/dinit.d/` and stay off until you run `dinitctl enable NAME`. `dinitctl list` shows what is running.
- **SELinux.** Containers have not been tried with FenrirOS's SELinux policy. If something is denied, `sudo dkreport --sections selinux,boot` collects it for a bug report.
- **Disk space.** Images and layers live in `/var/lib/docker` (Docker), `/var/lib/containers` (Podman as root), `~/.local/share/containers` (Podman as a user) and `/var/lib/incus`. Clean up with
  `podman system prune`, `docker system prune`, or `incus image list`.
- **Trust.** An image is someone else's software. Prefer official images, pin a version, and do not run a container with `--privileged` or with `/` mounted unless you mean to give it the machine.
- **Updates.** `apk upgrade` updates the tools, not the images; update images with `podman pull` or `docker pull`.
