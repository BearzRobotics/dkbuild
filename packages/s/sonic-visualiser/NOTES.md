# sonic-visualiser

Sonic Visualiser (Centre for Digital Music, Queen Mary University of London): an application to view and analyse
audio files: waveforms, spectrograms, peak-frequency and melodic-range spectrograms, and the results of Vamp analysis
plugins as layers (pitch tracks, note tracks, onsets, beats, chords, keys), with annotation and playback at another
speed or pitch (Rubber Band). For voice work: load a recording and run pYIN (vamp-plugin-pyin) to get a pitch track
and the notes sung, drawn over the spectrogram. Qt 6, Meson.

Source: the release asset sonic-visualiser-5.2.3.tar.gz, which contains the sub-libraries (svcore, svgui, svapp, the bq*
libraries, dataquay, piper, piper-vamp-cpp, checker) that the git tag fetches with its `repoint` script. It also has a
copy of vamp-plugin-sdk, used only when the system's is missing (meson.build's vamphostsdk_dep); the tree's
vamp-plugin-sdk 2.10 is used.

All of meson.build's Linux dependencies are required except portaudio (optional; built, as a fallback audio
output), opusenc (optional; built: Opus export) and libunwind (only for debug builds). JACK is opened with dlopen
(`-DDYNAMIC_JACK`): PipeWire's libjack is used when present; PulseAudio (PipeWire's pulse server) is the usual output.
New dependency recipes written for it: capnproto (Piper's serialisation; `capnp` runs at build time), liboggz,
libfishsound.

Besides the program, the build installs `piper-vamp-simple-server`, `piper-convert` and `vamp-plugin-load-checker`
(helpers that Sonic Visualiser runs to load plugins out of process), the desktop file and the scalable icon. No
AppStream metainfo upstream.

Vamp plugins are found in `$HOME/vamp`, `$HOME/.vamp`, `/usr/local/lib/vamp` and `/usr/lib/vamp` (or `VAMP_PATH`).
Plugin packs in the tree: vamp-plugin-sdk's examples, vamp-plugin-pyin, vamp-plugin-aubio, -nnls-chroma, -cepstral-pitchtracker,
-expressive-means, -match, vamp-plugin-qm (two qm-dsp files with unclear licences accepted on Debian's reading). They are AppStream add-ons of
this package (`<extends>sonic-visualiser</extends>`, the desktop file's name), not dependencies.

Default audio devices (2027-01-01, the user: apps must use the system's default input and output): upstream's
default audio driver setting is "" (auto), and bqaudioio's AudioFactory then tries JACK first, then PulseAudio, then
PortAudio. With PipeWire's libjack installed, JACK succeeds, and JACKAudioIO connects to the first physical
(hardware) ports, not to the device the desktop's sound settings chose. The package ships
`/etc/xdg/sonic-visualiser/Sonic Visualiser.conf` (files/audio-default.conf) with `[Preferences] audio-target=pulse`: QSettings
reads it when the user's own settings have no value (Qt 5 and 6 here are configured with sysconfdir /etc/xdg).
PulseAudioIO connects its record and playback streams with no device name, so the server's (PipeWire's) default
source and sink are used. Changing the driver in Preferences overrides it per user.

## History (newest first)

- 5.2.3 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
