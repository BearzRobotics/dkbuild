#!/bin/sh
# Firewall (firewalld) of the build server: what the package repository, the zine site and SSH need, nothing else.
#   sudo contrib/build-server-firewall.sh [OPTIONS]          show what would change (changes nothing; still needs root)
#   sudo contrib/build-server-firewall.sh --apply [OPTIONS]  do it
# Options:
#   --zone ZONE        the zone of the outside interface (default: the default zone)
#   --repo-http        repository on plain HTTP port 8080 (the router maps ports one to one; no HTTPS yet)
#   --repo-https       repository on 80 and 443 (Caddy binds them; needs cap_net_bind_service on caddy)
#   --zine PORT        also open the zine dev server's port (default: closed)
#   --no-ssh           close SSH (default: the ssh service stays open; set up keys-only first)
#   --ssh-from CIDR    open SSH only to this network (a rich rule), e.g. 192.168.1.0/24, instead of to everyone
#   --prune            also close ports and services that are open but not in this plan (otherwise they are only listed)
#   -h, --help
# With neither --repo-http nor --repo-https the repository ports are left as they are.
# Idempotent: running it again changes nothing. It never touches the zones of other interfaces (docker, libvirt).
# The router forwards what the firewall then lets in: a router forward alone opens nothing here, and a firewall rule
# alone is not reachable from outside.
set -eu

apply=no
zone=
repo=
zine=
ssh=yes
sshfrom=
prune=no

usage() { sed -n '2,/^# alone is not/s/^# \{0,1\}//p' "$0"; }
die() { echo "error: $*" >&2; exit 1; }

while [ $# -gt 0 ]; do
    case $1 in
    --apply) apply=yes ;;
    --zone) [ $# -ge 2 ] || die "--zone needs a name"; zone=$2; shift ;;
    --repo-http) repo=http ;;
    --repo-https) repo=https ;;
    --zine) [ $# -ge 2 ] || die "--zine needs a port"; zine=$2; shift ;;
    --no-ssh) ssh=no ;;
    --ssh-from) [ $# -ge 2 ] || die "--ssh-from needs a network"; sshfrom=$2; shift ;;
    --prune) prune=yes ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option $1" ;;
    esac
    shift
done
case $zine in ''|*[!0-9]*) [ -z "$zine" ] || die "--zine takes a port number" ;; esac
case $sshfrom in *[!0-9a-fA-F./:]*) die "--ssh-from takes a network like 192.168.1.0/24" ;; esac

# firewalld asks polkit (a password dialog on a desktop) for most calls from a user: run as root, for the dry run too
[ "$(id -u)" -eq 0 ] || die "run this as root (sudo $0 ...); without --apply it only shows what would change"
command -v firewall-cmd >/dev/null 2>&1 || die "firewalld is not installed (firewall-cmd missing)"
firewall-cmd --state >/dev/null 2>&1 || die "firewalld is not running (dinitctl start firewalld / systemctl start firewalld)"
[ -n "$zone" ] || zone=$(firewall-cmd --get-default-zone)
firewall-cmd --get-zones | tr ' ' '\n' | grep -qx "$zone" || die "no zone named $zone"

changes=0
fw() { firewall-cmd --permanent --zone="$zone" "$@"; }
run() {
    changes=$((changes + 1))
    if [ "$apply" = yes ]; then echo "+ $*"; "$@" >/dev/null; else echo "would run: $*"; fi
}

want_port() {   # PORT/PROTO
    if [ "$(firewall-cmd --permanent --zone="$zone" --query-port="$1")" = yes ]; then
        echo "ok: port $1 is open"
    else
        run firewall-cmd --permanent --zone="$zone" --add-port="$1"
    fi
}
want_service() {
    if [ "$(firewall-cmd --permanent --zone="$zone" --query-service="$1")" = yes ]; then
        echo "ok: service $1 is open"
    else
        run firewall-cmd --permanent --zone="$zone" --add-service="$1"
    fi
}
drop_port() {
    if [ "$(firewall-cmd --permanent --zone="$zone" --query-port="$1")" = yes ]; then
        run firewall-cmd --permanent --zone="$zone" --remove-port="$1"
    fi
}

echo "zone: $zone ($(firewall-cmd --get-active-zones | awk -v z="$zone" '$0 == z { getline; print $2; exit }'))"

# ---- the wanted set -------------------------------------------------------------------------------------------
wanted_ports=
case $repo in
http) wanted_ports="8080/tcp" ;;
https) wanted_ports="80/tcp 443/tcp" ;;
esac
[ -z "$zine" ] || wanted_ports="$wanted_ports $zine/tcp"
wanted_services=
if [ "$ssh" = yes ] && [ -z "$sshfrom" ]; then wanted_services=ssh; fi

for p in $wanted_ports; do want_port "$p"; done
for s in $wanted_services; do want_service "$s"; done

# SSH to one network only: a rich rule, and the plain ssh service must then be closed
rule="rule family=ipv4 source address=$sshfrom service name=ssh accept"
if [ "$ssh" = yes ] && [ -n "$sshfrom" ]; then
    if [ "$(firewall-cmd --permanent --zone="$zone" --query-rich-rule="$rule")" = yes ]; then
        echo "ok: ssh is open to $sshfrom"
    else
        run firewall-cmd --permanent --zone="$zone" --add-rich-rule="$rule"
    fi
    if [ "$(firewall-cmd --permanent --zone="$zone" --query-service=ssh)" = yes ]; then
        echo "note: the ssh service is open to everyone as well; with --ssh-from it should be closed"
        [ "$prune" = yes ] && run firewall-cmd --permanent --zone="$zone" --remove-service=ssh
    fi
fi
if [ "$ssh" = no ] && [ "$(firewall-cmd --permanent --zone="$zone" --query-service=ssh)" = yes ]; then
    run firewall-cmd --permanent --zone="$zone" --remove-service=ssh
fi

# a repository choice excludes the other one's ports
if [ "$repo" = http ]; then drop_port 80/tcp; drop_port 443/tcp; fi
if [ "$repo" = https ]; then drop_port 8080/tcp; fi

# what else is open in the zone
for p in $(firewall-cmd --permanent --zone="$zone" --list-ports); do
    case " $wanted_ports " in *" $p "*) continue ;; esac
    if [ "$prune" = yes ]; then run firewall-cmd --permanent --zone="$zone" --remove-port="$p"; else echo "note: port $p is open and not in this plan (--prune closes it)"; fi
done
for s in $(firewall-cmd --permanent --zone="$zone" --list-services); do
    case $s in ssh|dhcpv6-client) continue ;; esac
    if [ "$prune" = yes ]; then run firewall-cmd --permanent --zone="$zone" --remove-service="$s"; else echo "note: service $s is open and not in this plan (--prune closes it)"; fi
done

if [ "$apply" = yes ]; then
    if [ "$changes" -gt 0 ]; then
        firewall-cmd --reload >/dev/null
        echo "reloaded; $changes change(s) applied"
    else
        echo "nothing to change"
    fi
    firewall-cmd --zone="$zone" --list-all
else
    if [ "$changes" -gt 0 ]; then echo "$changes change(s) planned; add --apply (as root) to make them"; else echo "nothing to change"; fi
fi
