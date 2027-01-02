# lwt

LWT (Learning with Texts), community edition: learn a language by reading texts in it; unknown words are looked up
in web dictionaries and tracked with their status, with tests, feeds, audio and Anki export. PHP 8 with MariaDB/MySQL,
a vite-built front end (TypeScript, Alpine.js, Bulma). Unlicense (public domain).

Which LWT: the original SourceForge project (learning-with-texts) is no longer developed (its last releases are
years old; SourceForge refused our automated check, so its last version is not re-verified here). HugoFara's fork
(github.com/HugoFara/learning-with-texts, formerly HugoFara/lwt) is the maintained one, with tagged releases
(3.8.2, 2026-11-04): packaged from that. Its release assets are 350 MB per-architecture container images, not used;
the tag's source is built.

Build (as upstream's Dockerfile): `npm ci --ignore-scripts && npm run build:all` (vite: dist/ and sw.js; the
themes: dist/themes) with the npm packages from the store (npmdeps, package-lock.json, 665 packages; the install
scripts are cypress, esbuild and fsevents, not needed for the build: esbuild finds @esbuild/linux-x64 by itself),
then `composer install --no-dev` offline: composer.lock's 14 packages are the recipe's sources (codeload archives
of the locked commits), and files/composer-local.py (bookstack's) points the lock at them. The musl builds of
rolldown/lightningcss need libgcc_s.so.1: libunwind stands in, as in ntfy and trilium.

Layout, as bookstack: code in /usr/share/lwt, which is also the web root (upstream serves the project root and
guards it with .htaccess; files/nginx-lwt.conf mirrors those rules for nginx: src/, vendor/, config/, db/, data/
and dotfiles are not served, the legacy asset paths are rewritten, the rest goes to index.php). .env ->
/etc/lwt/env; var/ (logs) and media/ (the user's audio) -> /var/lib/lwt (tmpfiles). Tests (phpunit, vitest,
cypress) not run (`!check`): they need a MariaDB server and browsers.

Source change: config/parsers.php's Jieba entry points at /usr/bin/python3 and /usr/share/lwt/parsers (upstream's
are its Docker image's /opt paths); python-jieba is a rundep. Japanese: LWT's built-in MeCab parser runs `mecab` found
with `command -v mecab` (php-fpm clears the environment; dash's default PATH has /usr/bin); mecab-ipadic (the UTF-8
dictionary /etc/mecabrc names; it brings mecab) is a rundep. The external 'mecab-python' parser in
config/parsers.php keeps upstream's Docker paths: it needs the mecab-python3 module, which is not packaged. The NLP container in services/nlp
(a separate Python service upstream runs in Docker) is not packaged.

Installed inert (AGENTS.md rule 7): no service enabled, no nginx site, no database, no account. Upstream's
.env.example defaults to DB_USER=root with an empty password; it is only an example copied by the administrator,
and the README says to create a dedicated user. LWT has no login in its default single-user mode, so the example
nginx site listens on 127.0.0.1:8080 only; the README explains multi-user mode. Setup:
/usr/share/doc/lwt/README.FenrirOS. To update: the new tag's composer.lock (each dist.reference archive's
sha256) and package-lock.json (npmdeps fetches it).

## History (newest first)

- 3.8.2 r1 (2027-01-02, the maintainer: MeCab for Japanese in Lute): mecab-ipadic added to rundeps, setup comment updated (not built yet, so no release bump). Not built.
- 3.8.2 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
