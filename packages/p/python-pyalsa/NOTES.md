# python-pyalsa

pyalsa (the ALSA project): Python C extensions for alsa-lib: alsacard, alsacontrol, alsahcontrol, alsamixer and
alsaseq (the sequencer: MIDI ports and connections). Written for RaySession and Patchance, whose patchbay shows and
connects ALSA MIDI ports with it (HoustonPatchbay's alsa_manager; RaySession's alsapatch client); without it they
show JACK ports only ("recommended" upstream). Licence: LGPL-2.1-or-later (each source file's header; the sdist has
no licence file, so the header is installed as the licence). Source: release 1.2.14 from alsa-project.org, the
latest.

- Checked: `clang -march=x86-64 -fsyntax-only` passes on the five C files against the repository's alsa-lib 1.2.16.1
  and Python 3.15 headers. Nothing was built.

## History (newest first)

- 1.2.14 r1 (2027-01-01, the user: every plugin for the audio apps): written, for RaySession and Patchance. Not
  built.
