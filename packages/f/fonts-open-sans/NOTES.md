# fonts-open-sans

Needed by COSMIC (libcosmic's default interface font). The name COSMIC's recipes ask for; the fonts themselves are in
fonts-opensans-ttf.

## History (newest first)

- 0.20210927 r2 (2026-12-28): a meta package that depends on fonts-opensans-ttf. It had installed the same files
  (/usr/share/fonts/opensans/*.ttf) from an older commit of the same repository (googlefonts/opensans ebedbda, 2021;
  fonts-opensans-ttf is 3.003, bd7e376), so apk refused to install it beside fonts-opensans-ttf, which DKDE brings:
  every COSMIC package failed to install on the test machine ("trying to overwrite usr/share/fonts/opensans/OpenSans-Bold.ttf
  owned by fonts-opensans-ttf"). Not built.
- r1: the commit Alpine's font-opensans packaged (the repository tags no releases).
