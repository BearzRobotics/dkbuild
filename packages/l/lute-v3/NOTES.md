# lute-v3

Lute (Learning Using Texts) v3: learn a language by reading texts in it, looking words up and tracking how well
each is known; a rewrite of LWT in Python. A Flask web app that runs on the user's own machine (waitress serves
it; SQLite database) and is used in a web browser. MIT. Built from PyPI's sdist (`lute3`, the release upstream
publishes), because the git tag's archive lacks lute/db/language_defs (a git submodule, the ~70 language
definitions and tutorials).

How it is packaged (inert, a desktop program rather than a server):
- `lute` (files/lute) runs `python3 -m lute.main --local`: it listens on 127.0.0.1:5001 only. Upstream's
  entry point listens on every interface unless given `--local`; the wrapper replaces pip's. The Flask
  SECRET_KEY is a fixed string in upstream's code (lute/app_factory.py), another reason to keep it local. Users
  who want to read on a tablet on their network can run `python3 -m lute.main` themselves.
- The desktop entry runs files/lute-desktop in a terminal (which shows Lute's messages; closing it stops Lute):
  it starts Lute and opens http://localhost:5001 with xdg-open once it answers, or only opens the browser if
  Lute is already running. That is upstream's usage (start it, then open a browser), automated.
- Data: PlatformDirs' user data folder, ~/.local/share/Lute3 (database, images, audio, backups). No service, no
  account, nothing enabled.
- lute/config/config.yml is shipped as a copy of upstream's config.yml.prod: without it Lute copies that file
  into its own package folder on first start, which a user cannot write. (Upstream also uses ./config.yml when
  one exists in the current directory.)

Dependencies written for it: python-flask-sqlalchemy, python-flask-wtf, python-wtforms, python-natto-py,
python-jaconv, python-openepub, python-pypdf, python-subtitle-parser, python-ahocorapy. Version pins it does not
meet (installed with --no-deps, APIs used look unchanged, not run): platformdirs < 4 (tree: 4.16; Lute calls
PlatformDirs(...).user_data_dir) and waitress < 3 (tree: 3.0.2; Lute calls serve(app, host, port)). pyproject's
`toml` is not imported by any module, so it is not a rundep.

Japanese: Lute's Japanese parser uses MeCab through natto-py (which finds libmecab with mecab-config; Lute's
settings have a "MeCab path" field that sets MECAB_PATH, left empty it is not needed here). mecab-ipadic (the
UTF-8 IPAdic dictionary, /etc/mecabrc's default; it brings mecab) is a rundep, so Japanese works out of the box.
The tree has no optional-dependency field; ~50 MB for the dictionary was judged worth it, as python-jaconv and
natto-py are already unconditional. The Mandarin, Thai and Khmer parser plugins (separate PyPI packages, lute3-mandarin etc., in the
source's plugins/) are not packaged.

Tests not run (`!check`): the suite needs pytest, pytest-bdd and Playwright (a browser).

## History (newest first)

- 3.10.3 r1 (2027-01-02, the maintainer: MeCab for Japanese in Lute): mecab-ipadic added to rundeps (not built yet, so no release bump). Not built.
- 3.10.3 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written. Not built.
