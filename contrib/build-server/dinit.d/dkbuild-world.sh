#!/bin/sh
# Start the tree's world loop for the dkbuild-world service. dinit runs a service in SELinux's init_t, which may not run a
# program from a home folder or the build disk (denied: init_t execute user_home_t). As a .sh in /etc/dinit.d this file is
# labeled initrc_exec_t (fenriros.fc), so running it moves the service into initrc_t, the domain of the boot scripts.
# Installed by contrib/build-server/install-dinit.sh or contrib/build-server-setup.dksh, which fill in the tree.
exec @TREE@/contrib/worldloop.dksh
