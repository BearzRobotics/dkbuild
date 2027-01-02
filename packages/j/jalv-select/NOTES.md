# jalv-select

jalv.select (Hermann Meyer, brummer10): a small GTK 2 window that lists the installed LV2 plugins (through lilv),
filters them, keeps favourites, shows each plugin's presets, and starts the chosen one in jalv (a new `jalv.gtk3`
process, or another jalv front end from its list). It can sit in the system tray. Licence: Unlicense (LICENSE, and
the header of every source file).

Source: release v1.3 (2019-06-08), the latest; the tag archive. Upstream's git head moved to gtkmm 3 in 2021 but made
no release since, so the release is built, on gtkmm-2.4 (packaged for it: gtkmm2.4).

## Decisions

- patches/user-files.patch (jalv.select.cpp):
  - jalv.select wrote three files under fixed names in /tmp: `/tmp/state.ttl` (the preset it hands jalv with
    `-l`), `/tmp/jalv.interpreter` (the jalv programs found on PATH, written by a shell redirection) and the fifo
    `/tmp/jalv.select.fifo<uid>` (mode 0666; a second start tells the first one to show itself). On a machine with
    two users the first user's files are in the way of the second's, and a fixed name in /tmp can be made in advance
    by someone else. They go in the user's runtime directory now (Glib::get_user_runtime_dir: $XDG_RUNTIME_DIR, else
    the user's cache directory; made with mode 0700 if missing), quoted where they go through the shell, and the
    fifo is 0600.
  - The default front end was `jalv.gtk` (jalv's GTK 2 program), which jalv 1.10 no longer has; with nothing matched
    no front end was selected and starting a plugin ran nothing. It is `jalv.gtk3` now, jalv's desktop front end.
    The list still offers `jalv -s`, `jalv.qt6` and whatever else named jalv* is on PATH.
  The setup step checks both.
- gawk is a run-time dependency: the program list is made with `... | gawk ...` (upstream's line, kept).
- The Makefile's own flags (`-std=c++11`, pkg-config for gtkmm-2.4 and lilv-0, -lX11) are appended to ours; no CPU
  flags. It compiles the .po files (msgfmt) and gzips the two man pages (English, French) itself.
- No test.toml: the program opens the display (Gtk::Main) before it reads any option, so it cannot run in a test.
- Not checked, even by syntax: the host has no gtkmm-2.4 headers. It includes <fstream>, uses std::string,
  std::stringstream (through gtkmm) and std::vector; the lilv and old-style LV2 headers (lv2/lv2plug.in/...) are in
  the tree's lilv and lv2.

## Default audio

jalv.select makes no sound itself: it starts jalv, which connects the plugin's outputs to the default output
(packages/j/jalv/NOTES.md).

## History (newest first)

- 1.3 r1 (2027-01-01, the user: every plugin for the audio apps): written, with user-files.patch and the gtkmm2.4
  recipe. Not built.
