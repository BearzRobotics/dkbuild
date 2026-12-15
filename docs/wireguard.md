# Reaching the home network from outside (WireGuard)

Written 2026-12-14. **Not tested here**: no WireGuard tunnel has been set up in this tree yet, and nothing below has run on a FenrirOS machine.
The commands are the standard WireGuard and firewalld ones; check each step with the test list at the end.

## The idea

One machine in the house, always on (the closet server once it is installed), is the **gateway**. The router forwards **one UDP port**
(51820) to it. Your laptop and phone run WireGuard and, once the tunnel is up, reach every machine at home by its ordinary LAN address
(`192.168.1.x`): ssh to any of them, web interfaces, file shares. There is nothing to remember per machine and no port per machine.

- WireGuard is free software (in the Linux kernel; the tools are a small package). No subscription, no account, no one else's server: the tunnel ends in your own closet.
- It does not answer packets that carry no valid key, so a port scan of your address sees nothing on 51820. Caddy (80, 443) stays public for the repository and the site; ssh no longer needs to be.
- Your static public IP is the address you connect to. DNS does not change (the Porkbun records already point at it; you can also use a name such as `vpn.fenriros.dev` pointing at the same address).

```
 laptop / phone ──(UDP 51820, encrypted)──> router ──> gateway (wg0 10.44.0.1) ──> the LAN 192.168.1.0/24
   10.44.0.2 / .3                                          masquerades to the LAN address
```

- The tunnel network is `10.44.0.0/24` (anything that is not your LAN's range). The gateway is `10.44.0.1`; each device gets the next number.
- The gateway **masquerades** the tunnel traffic onto the LAN, so the other machines see the gateway's LAN address and need no route back. No change on the router besides the one forward.
- Only traffic for the home network goes through the tunnel (`AllowedIPs = 192.168.1.0/24, 10.44.0.0/24`); the rest of the laptop's traffic uses its normal connection.

## Packages (status 2026-12-14)

| what | package | in `repo/` now | note |
|------|---------|----------------|------|
| WireGuard tools `wg`, `wg-quick` | `wireguard-tools` | **not yet** (recipe exists, built by the next world pass) | its dinit service is `wg-quick-all` |
| the kernel part | `linux` | yes | `CONFIG_WIREGUARD=m` (hardware.config); `modprobe wireguard` |
| `wg-quick` needs | `bash`, `iproute2`, `openresolv` | yes | |
| firewall | `firewalld`, `nftables` | yes | |
| QR code for the phone | `qrencode` | yes | |

The installer's "VPN (WireGuard)" stack installs `wireguard-tools`. On Ubuntu (this PC): `sudo apt install wireguard qrencode`.

## 1. On the gateway

Run as root. Keep the private key in `/etc/wireguard` (mode 0700, the package creates the folder).

```sh
install -d -m 700 /etc/wireguard
cd /etc/wireguard
umask 077
wg genkey | tee gateway.key | wg pubkey > gateway.pub
```

Let the machine forward packets (FenrirOS: a file in `/etc/sysctl.d/`; Ubuntu the same):

```sh
echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/90-wireguard.conf
sysctl -p /etc/sysctl.d/90-wireguard.conf
```

Write `/etc/wireguard/wg0.conf` (mode 0600). `ListenPort` is the one the router forwards. The firewall lines put `wg0` in its own firewalld zone while the tunnel is up:

```ini
[Interface]
Address    = 10.44.0.1/24
ListenPort = 51820
PrivateKey = <the contents of gateway.key>
PostUp     = firewall-cmd --zone=wireguard --add-interface=wg0
PostDown   = firewall-cmd --zone=wireguard --remove-interface=wg0

# one [Peer] block per device, added in step 3
```

The firewalld part, once (the port, the zone, and permission for the tunnel to reach the LAN with masquerading):

```sh
firewall-cmd --permanent --zone=public --add-port=51820/udp
firewall-cmd --permanent --new-zone=wireguard
firewall-cmd --permanent --zone=public --add-masquerade
firewall-cmd --permanent --new-policy=wireguard-to-lan
firewall-cmd --permanent --policy=wireguard-to-lan --add-ingress-zone=wireguard
firewall-cmd --permanent --policy=wireguard-to-lan --add-egress-zone=public
firewall-cmd --permanent --policy=wireguard-to-lan --set-target=ACCEPT
firewall-cmd --reload
```

(`public` is the zone of the gateway's LAN interface; use its name if it is another zone. `contrib/build-server-firewall.dksh` shows the same style for the build server.)

## 2. On the router

One forward: **UDP 51820 to the gateway's LAN address** (give the gateway a fixed address or a DHCP reservation first). The router form takes the same port on both sides.
Nothing else is needed for the VPN. When the closet server takes over from beavercreek, the 80 and 443 forwards move to it too.

## 3. One key pair per device (laptop, phone, ...)

Make the device's keys **on the device** when you can (the phone app does it itself). On the laptop:

```sh
umask 077
wg genkey | tee laptop.key | wg pubkey > laptop.pub
```

Add the device to the gateway: a block in `/etc/wireguard/wg0.conf`, using the device's **public** key and the next number:

```ini
[Peer]
# laptop
PublicKey  = <the contents of laptop.pub>
AllowedIPs = 10.44.0.2/32
```

Apply it without dropping other devices: `wg syncconf wg0 <(wg-quick strip wg0)` (bash), or restart the tunnel.

The device's own file (`/etc/wireguard/home.conf` on a Linux laptop, or imported in the phone app):

```ini
[Interface]
Address    = 10.44.0.2/24
PrivateKey = <the contents of laptop.key>

[Peer]
PublicKey           = <the contents of gateway.pub>
Endpoint            = <your public address, or vpn.fenriros.dev>:51820
AllowedIPs          = 192.168.1.0/24, 10.44.0.0/24
PersistentKeepalive = 25
```

For a phone, put that file in `qrencode -t ansiutf8 < phone.conf` (on a machine you trust, then delete the file) and scan the code with the WireGuard app.

## 4. Start it

FenrirOS gateway: `dinitctl enable wg-quick-all` (starts every `/etc/wireguard/*.conf` at boot) and `dinitctl start wg-quick-all`.
Ubuntu: `sudo systemctl enable --now wg-quick@wg0`. Laptop on demand: `wg-quick up home`, `wg-quick down home`.

## Test, in this order

1. On the gateway: `wg show` lists the peer after it connects (look for a "latest handshake"); `ss -ulpn | grep 51820` shows the port.
2. From outside the house (phone on mobile data, not the home wifi): bring the tunnel up, then `ping 10.44.0.1`.
3. `ping 192.168.1.1` (the router) and `ssh user@192.168.1.NNN` to another machine: that is the masquerading working.
4. No handshake at all: the router forward (UDP, not TCP), the firewalld port, a typed key. A handshake but no pings to the LAN: `ip_forward`, the policy and the masquerade.

## Things to watch

- **Address clash:** if the place you connect from also uses `192.168.1.x`, the laptop cannot tell which is which. The cure is a less common LAN range at home (`192.168.77.0/24`, say).
- **Names, not numbers:** give each machine a DHCP reservation, then list the names in the laptop's `/etc/hosts`, or run Unbound on the gateway and add `DNS = 10.44.0.1` to the device's `[Interface]` (a resolver is in the "DNS resolver (Unbound)" stack).
- **Losing a device:** delete its `[Peer]` block on the gateway and restart the tunnel. Nobody else's key is affected.
- **ssh:** with the VPN up, forward only 80 and 443 on the router (the site and the repository) and **remove the 22 forward**: ssh is then reachable only through the tunnel. The fail2ban jails stay for Caddy.
- **Keys:** `gateway.key` and each `*.key` never leave the machine they belong to; a backup of `/etc/wireguard` belongs in an encrypted place.
