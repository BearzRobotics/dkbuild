# kimai

Kimai: time tracking for freelancers and teams (timesheets, customers, projects, activities, invoices,
exports, reports, a JSON API, SAML/LDAP). Symfony on PHP with MariaDB (or MySQL), served by nginx and php-fpm.
Built from source: the 145 Composer packages composer.lock pins are the recipe's sources (GitHub archives of
the locked commits), and composer.lock is pointed at them (files/composer-local.py), so composer installs
offline. The web front end's compiled CSS/JS is in the release tag (public/build). Layout: code in
/usr/share/kimai; .env is /etc/kimai/env (until it exists Kimai reads the shipped .env.dist); var/ (cache,
logs, data, plugins) is /var/lib/kimai. Setup: /usr/share/doc/kimai/README.FenrirOS. To update: regenerate the
sources from the new composer.lock (each dist.reference archive's sha256). Installed inert (docs/requests.md):
no service enabled, no site, no cron job, no credentials; the README says how to set it up.

- 2026-12-25: 2.71.0 -> 2.77.0 (upstream minor release; the pre-rebuild update batch). Not built.
- 2026-12-31: the Composer sources regenerated from the new release's composer.lock: the update had kept the old
  version's, and files/composer-local.py would have stopped at the first package whose locked commit has no archive
  (as bookstack did in the world). 87 packages have new commits (145 now). Each archive was downloaded
  from codeload.github.com and hashed. Not built.
