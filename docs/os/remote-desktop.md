# Remote desktop

FenrirOS ships several ways to reach a desktop from another machine. They differ in what you get (the whole screen, a separate login, one window) and in which session they work with, so there is no single "remote desktop". This page says which one to pick.

None of these is installed or running by default. Every server package installs a program and, where it has one, a service that is **off**; none ships a password, a key or a certificate, and none listens on the network until you turn it on. Install only the one you need, with `apk add`.

**Status.** These packages are new. They have been built for the repository but have not been tried with the dkde desktop yet, so treat the steps below as the intended use and report what does not work (`dkreport`, see [reporting.md](reporting.md)).

## Which one

| You want | Session | Use | Package |
|---|---|---|---|
| The screen you are looking at now, shared | dkde on Wayland (`dkde-compositor`) | VNC through wayvnc | `wayvnc` (with `neatvnc`, `aml`) |
| The screen you are looking at now, shared | dkde on X11 (`dkde-wm`) | VNC through x11vnc | `x11vnc` |
| Your own separate login, as when you sit at the machine | X11 | RDP through xrdp | `xrdp`, `xorgxrdp` |
| One program, shown on your machine | Wayland application | waypipe, over ssh | `waypipe`, `openssh` |
| One program, shown on your machine | X11 application | `ssh -X` (or `-Y`) | `openssh`, `xauth` |

"Shared" means the person at the machine and the person connecting see and control the same screen. A separate login (xrdp) starts a new desktop that does not exist until you connect.

## Rules that apply to all of them

- **Use an ssh tunnel** whenever you can. A VNC or RDP port on a network is a way into your desktop. With a tunnel the server listens only on the machine itself: `ssh -L 5900:localhost:5900 you@host`, then connect the client to `localhost:5900`.
- **Authentication and encryption stay on.** A VNC server without authentication gives the desktop to anyone who reaches the port.
- **Open a firewall port only if you leave the tunnel out** (firewalld: `firewall-cmd --permanent --add-port=5900/tcp`, then `--reload`), and close it again when you are done.
- **Turning a server off:** `dinitctl disable NAME`, or end the program you started by hand.

## wayvnc: the Wayland session

wayvnc shares the running Wayland session. dkde-compositor offers the protocols it needs (screen copy, virtual pointer and keyboard). It runs as a user service of the person whose desktop it is, and it is off.

1. `apk add wayvnc`
2. Copy `/usr/share/doc/wayvnc/config.example` to `~/.config/wayvnc/config`. It has authentication on and uses the system accounts through PAM. To allow only an ssh tunnel, set `address=127.0.0.1`.
3. Make the TLS certificate and key the file names (`tls_key.pem`, `tls_cert.pem`, `rsa_key.pem`); the example has the `openssl` commands. Keep the key files readable only by you (`chmod 600`).
4. Turn it on for your user: `dinitctl enable wayvnc`. The service needs the session's `WAYLAND_DISPLAY`, which the desktop session provides.
5. Connect with a VNC client that supports TLS (Remmina, TigerVNC, KRDC).

See `wayvnc(1)`, "CONFIGURATION".

## x11vnc: the X11 session

x11vnc shares an X display that is already running, such as the dkde X11 session. It has no service: you start it.

```
x11vnc -storepasswd
x11vnc -display :0 -auth guess -rfbauth ~/.vnc/passwd -localhost -forever -ssl SAVE
```

The first command stores a password in `~/.vnc/passwd` (mode 600). From the other machine, `ssh -L 5900:localhost:5900 you@host`, then connect a VNC client to `localhost:5900`. To listen on the network drop `-localhost`, keep `-ssl` and `-rfbauth`, and open 5900/tcp. Never run x11vnc without `-rfbauth` or `-passwd` on a network. More in `/usr/share/doc/x11vnc/README.fenriros`.

## xrdp: a separate X11 login

xrdp is an RDP server: the client shows a login screen, and after the login starts its own X11 desktop (`dkde-session --x11`). It works with Remmina, KRDC, `xfreerdp` and Windows' own client. Logins use the normal system accounts; root cannot log in through it.

1. `apk add xrdp xorgxrdp`
2. Make the TLS pair that `xrdp.ini` requires (the package ships none):

   ```
   openssl req -x509 -newkey rsa:4096 -sha256 -nodes -days 3650 -subj "/CN=$(hostname)" \
       -keyout /etc/xrdp/key.pem -out /etc/xrdp/cert.pem
   chmod 600 /etc/xrdp/key.pem
   xrdp-keygen xrdp /etc/xrdp/rsakeys.ini
   ```

3. `dinitctl enable xrdp` (it starts `xrdp-sesman` with it).
4. The port is 3389/tcp. Tunnel it (`ssh -L 3389:localhost:3389 you@host`), or open it in the firewall.

Sound redirection is not built (it needs PulseAudio's source, and FenrirOS uses PipeWire's pulse server). `xorgxrdp` is written for X.org's server and FenrirOS uses XLibre, so a session that fails to start is worth reporting. More in `/usr/share/doc/xrdp/README.fenriros`.

## waypipe: one Wayland program over ssh

waypipe works like `ssh -X` for Wayland programs: the program runs on the remote machine and its window appears on yours. It needs nothing running on either side beyond ssh, and both machines need waypipe installed.

```
waypipe ssh you@host some-wayland-program
```

waypipe compresses the connection (LZ4 or Zstd), can pass GPU buffers through Vulkan where both sides support it, and can use video compression for the window contents (`--video`). See `waypipe(1)`.

## ssh -X: one X11 program over ssh

```
ssh -X you@host some-x11-program
```

This needs `openssh` on both machines and `xauth` on the remote one, and the remote `sshd` must allow X forwarding (`X11Forwarding yes` in `/etc/ssh/sshd_config`). Use `-Y` only for a machine you trust: it gives the remote program wider access to your display.

## See also

- [vpn.md](vpn.md): reaching your network from outside, so the tunnel has somewhere to go.
- [hardening.md](hardening.md): what to leave closed.
