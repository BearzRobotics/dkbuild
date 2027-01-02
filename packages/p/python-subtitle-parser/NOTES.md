# python-subtitle-parser

subtitle-parser: reads SRT and WebVTT subtitles (Lute imports them as texts: SrtParser and WebVttParser, both present in 2.0). poetry-core. Its metadata asks for chardet < 6; the tree has 7.8 (installed with --no-deps); only its command line (main) uses chardet, through UniversalDetector, which chardet 7 is expected to keep (not verified). Tests not run (`!check`): they need pytest and test-only packages that are not build tools here.

## History (newest first)

- 2.0.1 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for lute-v3. Not built.
