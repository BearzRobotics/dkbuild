# passbolt

Passbolt CE: the open-source password manager for teams (server side; the browser extensions come from the
browser stores). CakePHP on PHP 8 with MariaDB or PostgreSQL, GnuPG through php-gnupg, served by nginx and
php-fpm. Built from source: the 102 Composer packages composer.lock pins are the recipe's sources (GitHub
archives of the locked commits), and composer.lock is pointed at them (files/composer-local.py), so composer
installs offline. The web UI's compiled JavaScript is in the source (webroot/js, from passbolt-styleguide).
Layout as Passbolt's Debian package: code in /usr/share/passbolt, config in /etc/passbolt, state in
/var/lib/passbolt, logs in /var/log/passbolt; the email queue runs from an example cron job (installed by the
user). Setup: /usr/share/doc/passbolt/README.FenrirOS. To update: regenerate the sources from the new
composer.lock (each dist.reference archive's sha256). Installed inert (docs/requests.md): no service enabled,
no site, no cron job, no credentials; the README says how to set it up.

- 2026-12-25: 5.17.0 -> 5.19.0 (upstream minor release; the pre-rebuild update batch). Not built.
- 2026-12-31: the Composer sources regenerated from the new release's composer.lock: the update had kept the old
  version's, and files/composer-local.py would have stopped at the first package whose locked commit has no archive
  (as bookstack did in the world). 24 packages have new commits (102 now). laminas/laminas-httphandlerrunner and lorenzo/cakephp-email-queue are no longer in the lock and left the list. Each archive was downloaded
  from codeload.github.com and hashed. Not built.
