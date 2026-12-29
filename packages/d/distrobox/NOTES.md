# distrobox

First imported from Chimera Linux cports (user/distrobox; cports is BSD-2-Clause, Copyright (c) Chimera Linux
contributors). From 2.0 it is a Go program (`distrobox`, with the v1 command names `distrobox-create` and so on as
links to it); the scripts that run inside a container (distrobox-init, distrobox-export, distrobox-host-exec) are still
shell scripts, installed beside it. Go modules come from `godeps`; the build is offline. `make install` installs the
upstream manual pages (made by upstream with pandoc) and the bash and zsh completions; there is no fish completion.

`patches/rootless-stop-SIGKILL.patch` (the 1.8 patch from Chimera, ported to the Go code): a rootless podman container
without `--init` is created with `--stop-signal=SIGKILL`. distrobox-init is the container's PID 1 and has no SIGTERM
handler, so SIGTERM does nothing to it and `podman stop` always waited 10 seconds before it killed the container
anyway. The flag comes before the user's own `--additional-flags`, so a `--stop-signal` of theirs wins. 1.8's patch did
this for `--init` containers too; 2.0 leaves those alone, so systemd in them keeps podman's own stop signal.

## History (newest first)

- 2.0.0 r1 (2026-12-28, the user: move to 2.0): 1.8.2.6 -> 2.0.0, the Go rewrite. The SIGKILL patch is ported (above).
  Dropped: Chimera's `rootful-export-pkexec.patch` and `files/distrobox.conf` (`distrobox_sudo_program="doas"`): Chimera
  has no sudo, FenrirOS does and has no doas, so the file named a program that is not packaged; distrobox's own default
  is sudo. With it, the rundeps polkit (for pkexec) and curl (2.0 downloads with Go's own HTTP client; the curl calls
  left are in distrobox-init, inside the container) go. Not built.
- 1.8.2.6 r2 (2026-12-25): stayed on 1.8.x: 2.0 was a rewrite in Go, and upstream's own installer still called v1 "the
  default and recommended for production"; a move to 2.x was to be its own recipe change.
