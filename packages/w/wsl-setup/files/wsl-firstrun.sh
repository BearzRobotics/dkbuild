# FenrirOS on WSL2: the first login as root (a fresh `wsl --import`) runs the user setup
[ "$(id -u)" = 0 ] && [ -n "${WSL_DISTRO_NAME:-}" ] && [ ! -e /var/lib/wsl-setup/done ] && [ -t 0 ] && /usr/sbin/wsl-firstrun
