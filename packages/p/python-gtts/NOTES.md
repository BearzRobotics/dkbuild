# python-gtts

gTTS: text to speech through Google Translate's speech service (a network service, used when the program runs;
nothing is downloaded at build time), as a library and the `gtts-cli` command. Mnemosyne's Google pronouncer
plugin uses it. Pure Python, setuptools.

Its metadata pins click < 8.2 (the tree has 8.5): the pin is for the `gtts-cli` command's option handling; it
is installed with `--no-deps` and the library part does not use click. If gtts-cli misbehaves with click 8.5,
that is where to look. Tests not run (`!check`): most of them call the network service.

## History (newest first)

- 2.5.4 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for mnemosyne. Not built.
