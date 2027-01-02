# performous

Karaoke, band and dancing game (GPL-2.0-or-later): sing into a microphone and the game shows and scores your pitch
against the song's notes, with a practice mode that shows the pitch you sing. Reads UltraStar, Frets on Fire and
StepMania songs. Written for the user's voice/singing apps (2027-01-01).

## Dependencies

All from the system (`SELF_BUILT_*=NEVER`), except Google's compact_enc_det (CED, text encoding detection for song
files), which no distribution ships and which has no release: 1.4.0's FindCed.cmake pins commit 28f46c18 of
performous's fork and would git clone it. That commit's archive is a second source, handed to FetchContent with
`FETCHCONTENT_SOURCE_DIR_CED` (a static library compiled into the game, as upstream builds it everywhere).
Written with it: cpp-httplib (web server), qrcodegen (QR code of the web server's address), libxml++ (5.0 API).
Aubio needs OpenBLAS (FindAubio.cmake requires BLAS with vendor openblas). Boost with locale, ICU, OpenCV (webcam),
PortMidi (MIDI drums), fmt 12 with spdlog 1.17 (external fmt).

Upstream would download when something is missing (the `AUTO` settings); `NEVER` plus `FETCHCONTENT_FULLY_DISCONNECTED`
make a missing library a configure error instead. `PERFORMOUS_WERROR=OFF`: upstream builds with -Werror by default.

## Licences

Code GPL-2.0-or-later; docs/license lists the data's: fonts (Droid Sans Mono Apache-2.0, Goblin One and New Rocker
OFL-1.1, GNU FreeFont FreeSans GPL with the font exception), the menu song (CC-BY-SA-3.0), CC-BY-4.0 (docs/license does not say which files),
Boost-licensed code. CED is Apache-2.0. All installed in /usr/share/licenses/performous.

## Songs

Performous ships no songs. Its site (performous.org, "Free Songs") links four UltraStar song packs on SourceForge,
packaged as data packages: ultrastar-songs-libre, ultrastar-songs-restricted, ultrastar-songs-jc, ultrastar-songs-shearer
(cf. their NOTES.md). Their files are in UltraStar Deluxe's folder /usr/share/ultrastardx/songs/<pack>, with a link
/usr/share/games/ultrastar/songs/<pack>: that is one of performous's default song folders (`paths/system-songs` in
data/config/schema.xml; also DATADIR/songs, /usr/share/performous/songs, ~/.ultrastar/songs), and performous's song
scan follows directory links (songs.cc: `follow_directory_symlink`).

## Audio devices (files/config.xml)

Upstream's default (`audio/devices` in data/config/schema.xml, backend Auto = ALSA on Linux, Platform::defaultBackEnd):
`dev="USBMIC" mics="blue,red"`, `dev="Microphone" mics="*"`, `mics="blue"`, `out=2`. An entry without `dev` takes the
first ALSA device with enough channels (portaudio.hpp findByChannels), which is usually the first card's hw device,
not the input and output the desktop's sound settings pick (and a hw device PipeWire holds is busy).

The package installs /etc/xdg/performous/config.xml, the system configuration performous reads between the schema and
the user's file (configuration.cc readConfig; PathCache sysConf is /etc/xdg/performous on Linux), so no source edit:
`dev="default" mics="blue"` and `dev="default" out=2` first, i.e. ALSA's default PCM, which pipewire-alsa
(/etc/alsa/conf.d/99-pipewire-default.conf) sends to PipeWire's default source and sink; then upstream's four entries
(SingStar/Rock Band USB microphones get the other colours; the channel-count fallbacks where no "default" exists).
A user's own setting in ~/.config/performous/config.xml still wins. Not tried on hardware.

## Desktop entry (data/performous.desktop)

Name=Performous, Comment=A karaoke game, Keywords=game;song;music;dance;karaoke;microphone;sound;singing;
No AppStream metainfo upstream.

## Tests

`BUILD_TESTS=ON` builds performous_test (GoogleTest: song parsers, engines, configuration); run with ctest. It is not
installed. The man page is made by help2man from `performous --help` at build time (upstream's rule).

## History (newest first)

- 1.4.0 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
- 1.4.0 r1 (2027-01-01, the maintainer: "yes to all three, opt them in"): the pinned compact_enc_det commit (no
  release exists) is opted in against the releases-only rule. Not built.
