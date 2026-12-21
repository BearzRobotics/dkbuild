#!/bin/sh
# Prepares Openfire's writable directories before it starts (the openfire-prepare service, as root): the skeleton from the package is copied
# to /etc/openfire and /var/lib/openfire for whatever is missing there; nothing that exists is overwritten, except the jars of the plugins
# the package ships (they follow the package version) and the link to the admin console plugin.
set -e
app=/usr/share/openfire
conf=/etc/openfire
data=/var/lib/openfire
mkdir -p "$conf" "$data/plugins" "$data/embedded-db" /var/log/openfire
for f in "$app"/skeleton/conf/*; do
    [ -e "$conf/${f##*/}" ] || cp -a "$f" "$conf/"
done
[ -d "$conf/security" ] || cp -a "$app/skeleton/security" "$conf/security"
for j in "$app"/skeleton/plugins/*.jar; do
    cp -f "$j" "$data/plugins/"
done
ln -sfn "$app/skeleton/plugins/admin" "$data/plugins/admin"
chown -R _openfire:_openfire "$conf" "$data" /var/log/openfire
chmod 750 "$conf" "$data"
