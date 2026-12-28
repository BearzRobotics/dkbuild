#!/bin/sh
# Install dkbuild's dinit services on the machine it runs on, for the dkbuild tree this script is in: dkbuild-cgroup
# (the memory-limited control group of the builds) and dkbuild-world (contrib/worldloop.dksh as the build account).
# The templates are in contrib/build-server/dinit.d/; build-server-setup.dksh installs the same ones for the /srv
# layout of the build server, together with Caddy, the firewall and the build account. This script does only the
# services, for a tree anywhere (a checkout in a home folder, the big folders linked to another disk).
#
#     contrib/build-server/install-dinit.sh                  show the plan (changes nothing)
#     sudo contrib/build-server/install-dinit.sh --apply     write the files
#
# Options:
#     --tree DIR    the dkbuild tree (default: the one this script is in)
#     --user NAME   the account the builds run as (default: the tree's owner); its home holds the signing key
#     --mem SIZE    memory limit of the build group (default: the RAM less 4 GiB, so the system keeps some)
#     --parallel N  builds at once in the world loop (default 1; big recipes, jobs:N, run alone anyway)
#     --root DIR    write under DIR instead of / (to look at the result)
#
#   The repository behind a reverse proxy (this machine builds; another machine's Caddy holds the names and the
#   certificates and forwards repo.fenriros.dev here over plain HTTP):
#     --repo-port PORT  also write /etc/caddy/Caddyfile from Caddyfile.backend.in: the repository on PORT, plain HTTP,
#                       read from the folder repo/x86_64 leads to; make /var/log/caddy; label that folder for Caddy
#                       under SELinux. Needs the caddy package (apk add caddy). Replaces an /etc/caddy/Caddyfile.
#     --proxy ADDR      let only ADDR (the proxy) reach PORT through firewalld (a rich rule in the default zone)
#     --enable          enable caddy, so it starts at every boot (dinitctl enable caddy); dkbuild-world is never enabled
#     -h, --help
#
# It writes /etc/dinit.d/dkbuild-cgroup, dkbuild-cgroup.sh, dkbuild-world, dkbuild-world.sh, /etc/dkbuild/env and /etc/dkbuild/cgroup.conf.
# Without --enable it enables and starts nothing: a world build runs for days, start it on purpose with `dinitctl start dkbuild-world`.
# Running it again rewrites only the files that differ.
set -eu

die() { echo "install-dinit: $*" >&2; exit 1; }
usage() { sed -n '2,/^$/{s/^# \{0,1\}//;p;}' "$0"; }

here=$(cd "$(dirname "$0")" && pwd)
tree=$(cd "$here/../.." && pwd)
user=
mem=
parallel=1
prefix=
apply=false
port=
proxy=
enable=false

while [ $# -gt 0 ]; do
    case $1 in
    --apply) apply=true ;;
    --enable) enable=true ;;
    --tree | --user | --mem | --parallel | --root | --repo-port | --proxy)
        [ $# -ge 2 ] || die "$1 needs a value"
        case $1 in
        --tree) tree=$2 ;;
        --user) user=$2 ;;
        --mem) mem=$2 ;;
        --parallel) parallel=$2 ;;
        --root) prefix=$2 ;;
        --repo-port) port=$2 ;;
        --proxy) proxy=$2 ;;
        esac
        shift
        ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; die "unknown option $1" ;;
    esac
    shift
done

[ -f "$tree/contrib/worldloop.dksh" ] || die "$tree is not a dkbuild tree (no contrib/worldloop.dksh)"
[ -n "$user" ] || user=$(stat -c %U "$tree")
home=$(getent passwd "$user" | cut -d: -f6) || die "no account $user"
[ -n "$home" ] || die "the account $user has no home folder"
if [ -z "$mem" ]; then
    kib=$(awk '/^MemTotal:/ { print $2 }' /proc/meminfo)
    gib=$((kib / 1048576 - 4))
    [ "$gib" -ge 2 ] || die "less than 6 GiB of RAM: give --mem"
    mem=${gib}G
fi
# the values go into service files and a sed expression: plain words only
for v in "$tree" "$user" "$home" "$mem"; do
    case $v in *[!A-Za-z0-9._/-]*) die "'$v' has characters other than letters, digits and . _ / -" ;; esac
done
case $parallel in 0* | *[!0-9]* | "") die "--parallel takes a number from 1" ;; esac
[ -z "$prefix" ] || [ -d "$prefix" ] || die "--root $prefix is not a folder"
repo=
status=
if [ -n "$port" ]; then
    case $port in '' | *[!0-9]*) die "--repo-port takes a number" ;; esac
    [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || die "--repo-port $port is not a port"
    # the folder that holds x86_64/: Caddy reads it directly, not through the tree (which may sit in a home folder)
    repo=$(readlink -f "$tree/repo/x86_64") || die "$tree/repo/x86_64 leads nowhere (disk not mounted?)"
    repo=$(dirname "$repo")
    case $repo in *[!A-Za-z0-9._/-]*) die "'$repo' has characters other than letters, digits and . _ / -" ;; esac
    # dkbuild's status.json (work/status), also read directly
    status=$(readlink -f "$tree/work")/status || die "$tree/work leads nowhere"
    case $status in *[!A-Za-z0-9._/-]*) die "'$status' has characters other than letters, digits and . _ / -" ;; esac
fi
if [ -n "$proxy" ]; then
    [ -n "$port" ] || die "--proxy needs --repo-port"
    case $proxy in *[!0-9a-fA-F.:/]*) die "--proxy takes an address or a network" ;; esac
fi
[ -n "$port" ] || ! $enable || die "--enable needs --repo-port (it enables caddy)"
live=false
[ -n "$prefix" ] || live=true
if $apply && [ -z "$prefix" ] && [ "$(id -u)" != 0 ]; then
    die "--apply writes to /etc: run it as root (sudo $0 --apply)"
fi

echo "tree $tree, account $user (home $home), memory limit $mem, $parallel build(s) at once"
$apply || echo "plan only (nothing is changed; add --apply)"

src=$here/dinit.d
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
changed=0

# put TEMPLATE DEST MODE: fill in the template and write it when it differs
put() {
    sed -e "s|@TREE@|$tree|g" -e "s|@USER@|$user|g" -e "s|@HOME@|$home|g" -e "s|@PORT@|$port|g" -e "s|@REPO@|$repo|g" -e "s|@STATUS@|$status|g" -e "s|@PARALLEL@|$parallel|g" \
        "$1" > "$tmp/f"
    dest=$prefix$2
    if [ -f "$dest" ] && cmp -s "$tmp/f" "$dest"; then
        echo "ok: $2"
        return
    fi
    changed=$((changed + 1))
    if $apply; then
        install -D -m "$3" "$tmp/f" "$dest"
        echo "+ wrote $2"
    else
        echo "would write $2"
    fi
}

printf '# the memory limit of the build group (dkbuild-cgroup service); leave room for the system\nMEMORY_MAX=%s\n' "$mem" > "$tmp/cgroup.conf"
# dinit reads a service description and its env-file when it loads the service, not at each start: a change to
# these needs `dinitctl reload` (cgroup.conf and the .sh files are read at each start, so they do not)
loaded=$changed
put "$src/dkbuild-cgroup" /etc/dinit.d/dkbuild-cgroup 644
put "$src/dkbuild-cgroup.sh" /etc/dinit.d/dkbuild-cgroup.sh 755
reload_cgroup=$((changed - loaded))
loaded=$changed
put "$src/dkbuild-world" /etc/dinit.d/dkbuild-world 644
put "$src/dkbuild-world.sh" /etc/dinit.d/dkbuild-world.sh 755
loaded_world=$((changed - loaded))
loaded=$changed
put "$src/dkbuild.env" /etc/dkbuild/env 644
reload_world=$((loaded_world + changed - loaded))
put "$tmp/cgroup.conf" /etc/dkbuild/cgroup.conf 644

# step WHAT COMMAND...: a change to the running system, made only with --apply and not under --root
step() {
    what=$1
    shift
    if ! $live; then
        echo "skipped (--root): $what"
    elif $apply; then
        echo "+ $what"
        "$@" || echo "warning: failed: $what" >&2
    else
        echo "would: $what"
    fi
}

if [ -n "$port" ]; then
    echo "== caddy: the repository ($repo) on plain HTTP port $port"
    $live && ! getent passwd caddy > /dev/null && echo "warning: no caddy account: apk add caddy first" >&2
    put "$here/Caddyfile.backend.in" /etc/caddy/Caddyfile 644
    if [ -d "$prefix/var/log/caddy" ]; then
        echo "ok: /var/log/caddy"
    else
        step "make /var/log/caddy (owned by caddy)" install -d -o caddy -g caddy -m 750 /var/log/caddy
    fi
    # SELinux: Caddy runs as httpd_t, which reads only web content. A disk from another machine is unlabeled_t, and the
    # policy has no rule for a folder like /mnt/dkbuild. The rule is a small CIL module, not `semanage fcontext`: semanage
    # needs the audit package's Python bindings, which FenrirOS does not build (packages/a/audit). dkbuild writes new
    # packages inside repo/<arch> (.part, then a rename there), so they take the folder's label and one relabel is enough.
    # The same for work/status (status.json, written there the same way): made here, so that it has the label from the start.
    if [ -d "$prefix/sys/fs/selinux" ] || { $live && [ -d /sys/fs/selinux ]; }; then
        printf '; the package repository and the build status, served by Caddy (contrib/build-server/install-dinit.sh)\n(filecon "%s(/.*)?" any (system_u object_r httpd_sys_content_t ((s0) (s0))))\n(filecon "%s(/.*)?" any (system_u object_r httpd_sys_content_t ((s0) (s0))))\n' "$repo" "$status" > "$tmp/cil"
        before=$changed
        put "$tmp/cil" /etc/dkbuild/dkbuild_repo.cil 644
        if [ "$changed" != "$before" ] || { $live && ! semodule -l 2> /dev/null | grep -qx dkbuild_repo; }; then
            step "SELinux: install the module dkbuild_repo ($repo is web content)" semodule -i /etc/dkbuild/dkbuild_repo.cil
            step "SELinux: restorecon -R $repo" restorecon -R "$repo"
            [ -d "$status" ] || step "make $status" install -d -o "$user" -m 755 "$status"
            step "SELinux: restorecon -R $status" restorecon -R "$status"
        else
            echo "ok: SELinux module dkbuild_repo"
        fi
    fi
    if [ -n "$proxy" ]; then
        rule="rule family=$(case $proxy in *:*) echo ipv6 ;; *) echo ipv4 ;; esac) source address=$proxy port port=$port protocol=tcp accept"
        if $live && firewall-cmd --permanent --query-rich-rule="$rule" > /dev/null 2>&1; then
            echo "ok: firewalld lets $proxy reach $port"
        else
            step "firewalld: let only $proxy reach port $port" firewall-cmd --permanent --add-rich-rule="$rule"
            step "firewalld: reload" firewall-cmd --reload
        fi
    else
        echo "note: no --proxy: port $port stays closed in firewalld, so the proxy cannot reach it yet"
    fi
    if $enable; then
        if $live && [ -e /etc/dinit.d/boot.d/caddy ]; then
            echo "ok: caddy is enabled"
        else
            step "enable caddy (starts now and at every boot)" dinitctl enable caddy
        fi
    fi
fi

# the labels of fenriros.fc: the .sh as an init script, the rest etc_t (a file made by install can carry another)
if $apply && [ -z "$prefix" ] && [ "$changed" -gt 0 ] && command -v restorecon > /dev/null; then
    restorecon -v /etc/dinit.d/dkbuild-cgroup /etc/dinit.d/dkbuild-cgroup.sh /etc/dinit.d/dkbuild-world /etc/dinit.d/dkbuild-world.sh /etc/dkbuild/env /etc/dkbuild/cgroup.conf || :
fi

echo
if [ "$changed" -eq 0 ]; then
    echo "nothing to change"
elif ! $apply; then
    echo "$changed file(s) to write; run again with --apply (as root)"
fi
[ -f "$home/.config/dkbuild/signing.rsa" ] || [ -n "$prefix" ] || echo "note: no $home/.config/dkbuild/signing.rsa: the build cannot sign"
[ -x "$tree/zig-out/bin/dkbuild" ] || echo "note: $tree/zig-out/bin/dkbuild is missing: run zig build in the tree first"
if [ "$reload_world" -gt 0 ] || [ "$reload_cgroup" -gt 0 ]; then
    which=
    [ "$reload_cgroup" -gt 0 ] && which="dkbuild-cgroup"
    [ "$reload_world" -gt 0 ] && which="${which:+$which and }dkbuild-world"
    if $apply; then
        echo "NOTE: $which changed; dinit keeps the description and env file it loaded. Before the next start:"
    else
        echo "NOTE: $which would change; after --apply, before the next start:"
    fi
    [ "$reload_world" -gt 0 ] && echo "        dinitctl stop dkbuild-world; dinitctl reload dkbuild-world"
    [ "$reload_cgroup" -gt 0 ] && echo "        dinitctl reload dkbuild-cgroup   (while it is stopped)"
fi
[ -z "$port" ] || $enable || echo "caddy:          dinitctl enable caddy        (starts it now and at every boot)"
echo "start a build:  dinitctl start dkbuild-world    (as root; logs: $tree/work/world<n>.log and /var/log/dkbuild-world.log)"
echo "stop it:        dinitctl stop dkbuild-world      (dkbuild-cgroup stays up; stopping it ends the compilers left)"
echo "after a reboot: only if enabled (dinitctl enable dkbuild-world); this script enables nothing"
