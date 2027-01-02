# vamp-plugin-aubio

vamp-aubio-plugins (Paul Brossier): Vamp plugins over the aubio library: pitch (aubio's YIN, YIN-FFT, spectral comb,
Schmitt trigger and fast-comb detectors), note tracker, onsets, beat tracker/tempo, silence, MFCC, mel band energy
and spectral descriptors. A second pitch tracker beside pYIN for Sonic Visualiser and Audacity.

0.5.1 (2017) is the latest release. Upstream's build_linux.sh downloads aubio and the Vamp SDK into contrib/ and builds
with waf; the recipe uses Makefile.linux (also upstream's) with its variables pointed at the system's aubio (shared) and
Vamp SDK (headers, libvamp-sdk.a linked statically), overridden on make's command line, so no file is edited.
Installed in /usr/lib/vamp with its .cat and .n3. AppStream add-on like vamp-plugin-pyin's (same `<extends>`).

## History (newest first)

- 0.5.1 r1 (2027-01-01, the user: voice/singing apps; Vamp plugins for sonic-visualiser): written. Not built.
