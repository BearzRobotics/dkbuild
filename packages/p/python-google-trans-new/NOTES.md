# python-google-trans-new

google_trans_new: an unofficial client for Google Translate's web endpoint (not the paid Cloud API), MIT. Mnemosyne's
Google translator plugin imports it (only when the plugin is used). Upstream's last release is 1.1.9 (2020) and the
repository's last commit 2022-10-06: it is unmaintained, and since it scrapes a private endpoint it may stop
working whenever Google changes it. Packaged because Mnemosyne's feature needs it (AGENTS.md rule 3); if it turns
out to be broken, the maintainer may prefer to drop it and leave Mnemosyne's translator plugin without a backend.

Source change (setup): upstream passes `verify=False` to requests, so TLS certificates were not checked; the
argument is removed so they are. Tests not run (`!check`): there are none besides a network call.

## History (newest first)

- 1.1.9 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for mnemosyne; TLS verification restored. Not built.
