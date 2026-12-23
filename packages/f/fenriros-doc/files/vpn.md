# VPN: reaching your network from outside (WireGuard, OpenVPN, headscale)

A VPN gives a laptop or phone an encrypted link to a machine at home, so that one open port on your router replaces a forwarded port for every service. FenrirOS does not install or enable any VPN;
this page says which ones are packaged and how to set up the simplest. The commands are the standard ones for each program; **they have not been followed on a real FenrirOS machine yet**. If
something does not work, run `sudo dkreport` and send it with what you typed.

## Which one

| | package | what it is | choose it when |
|---|---|---|---|
| **WireGuard** | `wireguard-tools` (the kernel part is in `linux`, `CONFIG_WIREGUARD=m`) | a small, fast tunnel between machines that know each other's public keys; one UDP port; no accounts, no certificates | you run both ends, and want the simplest setup (below) |
| **OpenVPN** | `openvpn`, and `networkmanager-openvpn` for the desktop's network menu | the long-standing TLS VPN; many companies and VPN providers give you a `.ovpn` file | you must join an OpenVPN server that somebody else runs |
| **headscale** | `headscale` | a self-hosted control server for the Tailscale protocol, which makes WireGuard tunnels between many machines without a port per machine | you have many machines and want them to find each other by themselves; this is for people who already know what a mesh VPN is |

For all three: the VPN reaches **your** machine, so the machine at the other end has to be one you look after (updates, a firewall, ssh by key). A VPN does not make an unpatched service safe.

## WireGuard, step by step

The picture: one machine that is always on (the **gateway**) has the router forward one UDP port to it. Your laptop (the **peer**) connects to it, and once the tunnel is up, it reaches the other
machines of your network by their ordinary addresses. In this page the example networks are: your LAN `192.168.50.0/24`, the tunnel `10.8.0.0/24` (the gateway is `10.8.0.1`, the laptop `10.8.0.2`; use
any range that is not your LAN's), and your public address or name `vpn.example.org`. Replace them with yours.

**1. Install, on the gateway and on the laptop**

```sh
sudo apk add wireguard-tools qrencode      # qrencode only if you will add a phone
sudo modprobe wireguard                    # the kernel part; it loads by itself when a tunnel is created
```

**2. Make a key pair on each machine.** The private key never leaves the machine that made it; only the public key is copied to the other side.

```sh
umask 077
sudo mkdir -p /etc/wireguard
wg genkey | sudo tee /etc/wireguard/private.key | wg pubkey | sudo tee /etc/wireguard/public.key
```

**3. The gateway: `/etc/wireguard/wg0.conf`** (mode 0600)

```ini
[Interface]
Address = 10.8.0.1/24
ListenPort = 51820
PrivateKey = <the gateway's private key>

[Peer]
# the laptop
PublicKey = <the laptop's public key>
AllowedIPs = 10.8.0.2/32
```

Let it pass traffic on to the network, and open the port. With firewalld (the zone name is the one your network interface is in; `firewall-cmd --get-active-zones` shows it):

```sh
echo 'net.ipv4.ip_forward = 1' | sudo tee /etc/sysctl.d/90-wireguard.conf && sudo sysctl --system
sudo firewall-cmd --permanent --add-port=51820/udp
sudo firewall-cmd --permanent --add-masquerade     # the other machines then see the gateway's address and need no route back
sudo firewall-cmd --reload
```

On the router, forward **UDP 51820** (and nothing else) to the gateway's address. WireGuard does not answer packets that carry no valid key, so a port scan of your address sees nothing on that port.

**4. The laptop: `/etc/wireguard/wg0.conf`** (mode 0600)

```ini
[Interface]
Address = 10.8.0.2/24
PrivateKey = <the laptop's private key>

[Peer]
PublicKey = <the gateway's public key>
Endpoint = vpn.example.org:51820
AllowedIPs = 192.168.50.0/24, 10.8.0.0/24
PersistentKeepalive = 25
```

`AllowedIPs` is what goes through the tunnel: here only your home network and the tunnel itself, so the rest of the laptop's traffic uses its normal connection. Put `0.0.0.0/0, ::/0` there instead to send
everything through home.

**5. Start it, and look**

```sh
sudo wg-quick up wg0        # now
sudo wg show                # "latest handshake" appears after the first packet; ping 10.8.0.1 starts one
sudo wg-quick down wg0
```

To bring the tunnel up at every boot, enable the service, which runs `wg-quick` for every `/etc/wireguard/*.conf`: `sudo dinitctl enable wg-quick-all`. `wg-quick` needs `bash`, `iproute2` and
`openresolv`, which the package pulls in.

**A phone.** Make a third key pair (on the gateway is fine), write the phone's config like the laptop's, add the phone as another `[Peer]` on the gateway (`AllowedIPs = 10.8.0.3/32`), and show the
config as a QR code for the WireGuard app to scan: `qrencode -t ansiutf8 < phone.conf`. Delete the file afterwards, because it holds the phone's private key.

**A helper.** `contrib/wireguard-setup.dksh` in the dkbuild tree does the gateway side for you (`init`, then `add NAME` for each device, with a QR code). It shows a plan unless you add `--apply`, and its
defaults are the example networks of a typical home (`192.168.1.0/24`, `10.44.0.0/24`): pass `--lan` and `--net` for yours.

**If it does not work.** No handshake: the router forward, the public address, or the port is wrong (a typo in a public key also gives no handshake and no error). A handshake but no traffic: `ip_forward`
is off, the firewall blocks it, or `AllowedIPs` on one side does not include the address you are pinging.

## OpenVPN (joining someone else's server)

```sh
sudo apk add openvpn                       # and networkmanager-openvpn, to use the desktop's network menu instead
```

From the network menu: add a VPN connection, import the `.ovpn` file you were given. From the command line: copy the file to `/etc/openvpn/openvpn.conf` (the service reads only that name), keep any
certificate and key files it names next to it with mode 0600, and `sudo dinitctl enable openvpn`. Its log is `/var/log/openvpn.log`. Samples of server and client files are in
`/usr/share/doc/openvpn/sample/sample-config-files`; running your own OpenVPN server needs a certificate authority, which is more work than WireGuard.

## headscale

`headscale` is installed inert: no configuration, no user, no key, nothing enabled. Its package README (`/usr/share/doc/headscale/README.FenrirOS`) lists the first steps. The clients that join the network are
the Tailscale programs, which are not in this repository; check `apk search tailscale` before you plan around it.

## Keep it safe

- A private key is a password: mode 0600, never in an e-mail, a chat, a git repository or a bug report. If one leaks, remove its `[Peer]` on the other side and make a new pair.
- Forward only the VPN's one UDP port from the router. Do not forward ssh, a web interface or a vault to the internet because "it is behind a VPN anyway".
- Machines that should only be reached over the tunnel can listen only there: bind the service to the tunnel address, or allow its port only from the tunnel network in the firewall.
