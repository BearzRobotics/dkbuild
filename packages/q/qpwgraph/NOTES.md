# qpwgraph

qpwgraph (Rui Nuno Capela, rncbc, the author of QjackCtl): a Qt graph of PipeWire's nodes and ports (audio, video, MIDI,
and ALSA sequencer MIDI), where connections are made by dragging, and saved as patchbays that can be re-applied when
the same nodes appear. FenrirOS's sound is PipeWire (also its JACK), so this is the patchbay for JACK programs (Ardour,
Carla) as well.

Release 1.1.0 (2026-12-10, tag v1.1.0, the latest; GitLab's tag archive). CMake, Qt6 (qtbase, qtsvg), libpipewire-0.3,
alsa-lib. Installs org.rncbc.qpwgraph.desktop, its metainfo, a MIME type for .qpwgraph patchbay files, icons and a man
page. No translations and no test suite.

Desktop entry as upstream: Name=qpwgraph, GenericName=PipeWire Graph/Patchbay, Comment=qpwgraph is a PipeWire graph Qt GUI
interface, Keywords=PipeWire;MIDI;ALSA;JACK;Qt;. Added for the software centre: audio;patchbay;routing;connections;
(`pipewire` is there already, as PipeWire).

## History (newest first)

- 1.1.0 r1 (2027-01-01, the user: Carla and qpwgraph): written. Not built.
