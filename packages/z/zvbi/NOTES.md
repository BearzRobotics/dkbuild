# zvbi

Library and tools for the vertical blanking interval of analogue and digital TV (Teletext, closed captions, WSS) from
V4L2 and DVB devices. GStreamer's teletextdec (gst-plugins-bad) decodes Teletext subtitles with it. The licence terms
differ by file (COPYING.md lists them).

## History (newest first)

- 0.2.47 r1 (2026-12-28): the first build failed in a parallel make race of upstream's src/Makefile.am (two font rules
  share the helper program xbmfont-tmp and each deletes it); setup gives each rule its own helper. Not built.
- 0.2.47 (2026-12-25): 0.2.46 -> 0.2.47 (upstream patch release; the pre-rebuild update batch). Not built.
