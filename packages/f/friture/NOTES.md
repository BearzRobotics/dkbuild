# friture

Friture: real-time analysis of live audio from the microphone: scope, levels, octave spectrum, FFT spectrum, 2D
spectrogram, delay estimator and a pitch tracker (the note and its frequency as a line over time), useful to watch
one's own voice while singing or speaking. Python, PyQt5 with Qt Quick (QML) for the plots, four small Cython
extensions (friture_extensions/, built by setup.py against numpy's headers). Audio input through python-sounddevice
and python-rtmixer (PortAudio).

Qt 5, not Qt 6: 0.54 imports PyQt5 and its QML uses QtQuick 2, QtQuick.Controls 2 (qt5-qtquickcontrols2), QtQuick
.Dialogs 1.3 (qt5-qtquickcontrols), QtQuick.Shapes and QtQuickWidgets (qt5-qtdeclarative).

Dependencies, against upstream's pyproject.toml (checked 2027-01-01 by grepping the imports of friture/):
- Upstream pins exact versions (numpy 2.3.2, Cython 3.1.3, PyQt5 5.15.11, ...) for its bundles; the tree's versions
  are used (numpy 2.5, Cython 3.3, PyQt5 5.15.12). pip runs with --no-deps and --no-build-isolation, so the pins are
  not enforced.
- pyinstaller: only for upstream's AppImage/dmg/msi bundles; not packaged.
- pyrr and docutils: listed, but nothing in 0.54 imports them; not in rundeps (python-pyrr is not packaged).
- scipy and matplotlib: only in filter_design.py and the colormap generator, scripts that generated files shipped in
  the source; not needed at run time.

The desktop file (appimage/friture.desktop, installed by setup's data-files) has `Exec=usr/bin/friture` for the
AppImage's root; the recipe changes it to `Exec=friture`. Icons from resources/images/friture.iconset. Upstream has no
AppStream metainfo.

Default audio devices (2027-01-01, the user: apps must use the system's default input and output): upstream
already does this. audiobackend.py opens PortAudio's default input device first (`query_devices(kind='input')`)
and lists the default output first; nothing to change in the package. PortAudio's default host API on Linux is
ALSA, and its default device is the ALSA PCM named "default". That reaches PipeWire, and so the device the desktop
picks, only when ALSA's default is routed to PipeWire (pipewire's 99-pipewire-default.conf linked into
/etc/alsa/conf.d); as of 2027-01-01 FenrirOS's pipewire package does not link it (reported to the maintainer).

## History (newest first)

- 0.54 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
