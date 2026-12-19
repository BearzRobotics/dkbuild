# What an ISO is expected to hold, from its NAME and never from its contents: a developer image that lost its compiler
# must fail, not skip the test. Sourced by iso-check.sh and iso-boot.sh (tests/iso-install.py has the same table).
#
#   iso_profile ISO [PROFILE]   sets image, profile, compilers, desktop, server (yes/no); PROFILE overrides the name
#
# server: neither compilers nor desktop, the guard services enabled. cli-devel: compilers. desktop: the desktop.
# desktop-devel: both. full (a name not listed here): everything, so a new image is never tested too little.
# shellcheck disable=SC2034  # the variables are for the script that sources this
iso_profile() {
    image=$(basename "$1" .iso | sed -e 's/^FenrirOS-v[0-9]*-//' -e 's/-[0-9]\{8\}-[0-9]\{4\}\(-[0-9]*\)\{0,1\}$//')
    profile=${2:-}
    if [ -z "$profile" ]; then
        case $image in
            server) profile="server" ;;
            buildserver | dkde-devel-cli) profile="cli-devel" ;;
            dkde) profile="desktop" ;;
            dkde-devel | uj) profile="desktop-devel" ;;
            *) profile=full ;;
        esac
    fi
    case $profile in
        server) compilers=no desktop=no server=yes ;;
        cli-devel) compilers=yes desktop=no server=no ;;
        desktop) compilers=no desktop=yes server=no ;;
        desktop-devel | full) compilers=yes desktop=yes server=no ;;
        *) echo "unknown profile '$profile' (server, cli-devel, desktop, desktop-devel, full)" >&2; return 1 ;;
    esac
}
