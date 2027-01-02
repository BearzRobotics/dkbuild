# dream-voicetraining

Dream-VoiceTraining: records your voice and measures pitch (F0), formants/resonance and voice quality (jitter,
shimmer, harmonicity) through Praat (parselmouth), and keeps sessions so progress can be followed over time. Python,
PySide6 UI, pyqtgraph plots, sounddevice/PortAudio capture.

- Install: no setup.py/pyproject. Done as upstream's own `packaging/PKGBUILD` (AUR): files under
  `/usr/lib/dream-voicetraining`, launcher `packaging/dream-voicetraining.sh` (`exec /usr/bin/python3
  /usr/lib/dream-voicetraining/main.py`), desktop file, icons. Upstream's `install.sh` (curl | bash) is not used.
- No compiled code: `!strip`.
- Dependencies from `requirements.txt` and the PKGBUILD: pyside6 (our PySide6 6.12.0, built with Qt 6.12.0),
  python-pyqtgraph, python-numpy, python-sounddevice, python-praat-parselmouth, portaudio, python-colorama
  (pyqtgraph imports it; the PKGBUILD notes a start-up crash without it). python-setproctitle is optional upstream
  (falls back to prctl) and small, so it is a rundep.
- Licences (THIRD_PARTY_NOTICES.md): the program is GPL-3.0-or-later because it links Praat (GPL-3.0) through
  parselmouth; PySide6/Qt LGPL-3.0, pyqtgraph MIT, NumPy BSD-3-Clause, sounddevice MIT, PortAudio MIT. All
  compatible; both files are installed in /usr/share/licenses.
- Update check (core/updates.py): asks GitHub's releases API for the newest release only after the user agreed once
  (a one-time question; Settings → Info). Installed under /usr/lib it counts itself as an AUR install and, when there
  is an update, its message says "update with paru -Syu dream-voicetraining", which is wrong on FenrirOS (harmless;
  not changed).
- Default audio devices (the user, 2027-01-01: every voice/singing app uses the system default in and out of the
  box): upstream's default already does. The input list starts with "System default" (DEFAULT_KEY, ui/live_tab.py),
  selected when no device was remembered; it opens `sd.InputStream(device=None)`, PortAudio's default input.
  Playback is `sd.play()` without a device, PortAudio's default output. Our portaudio (19.7.0) initialises ALSA first
  (src/os/unix/pa_unix_hostapis.c), and its ALSA host API makes the ALSA "default" PCM the default device
  (pa_linux_alsa.c), which FenrirOS routes to PipeWire's default source and sink. When the user picks a PipeWire
  source by name, the app sets PULSE_SOURCE for that stream (voice/audio.py). Nothing changed in the source.
- No separately released content (exercise or voice data): the releases carry only AppImage/Windows builds of the
  same program.
- Tests: the suite runs offscreen (conftest.py sets QT_QPA_PLATFORM=offscreen and stubs sounddevice when PortAudio
  has no device).

## History (newest first)

- 1.2.1 r1 (2027-01-01, the user: voice/singing apps): written. Not built.
