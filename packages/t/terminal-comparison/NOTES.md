# terminal-comparison

terminal-comparison: Contour's measured comparison of terminal emulators (Unicode widths, VT sequences, DEC modes), with its harness.
Added 2026-12-05 (the user: "I want it as a package. The ultimate goal is to be available for dkconsole to test"). Pinned to a commit
(the repository has no tags). It ships the harness, the committed results and report (results/, REPORT.md, docs/), the data and the
patch the harness hashes into its provenance, in /usr/share/terminal-comparison, and a wrapper `terminal-comparison` that works on a
writable copy of that tree in the user's data directory. The measuring tool is the ucs-detect package (patched as the harness expects;
harness/setup-ucs-detect.sh, which clones and pip-installs it, is not shipped: nothing may download at run time). Harness-launched
terminals need Xvfb and xdpyinfo (weston too, for the Wayland ones such as foot); whichever of contour, kitty, foot,
wezterm, alacritty, xterm... is installed gets measured. dkconsole runs on a VT, not in a display: run ucs-detect on it by hand, or add
a harness entry once dkconsole can be started from a script. UNTESTED: not built, not run.

## History (newest first)

- 0_git20260719 r3 (2026-12-28): the run-time dependency is cmd:Xvfb, which xlibre-xserver and xserver-xorg both
  provide, instead of xlibre-xserver: the two servers conflict, so on a system with xserver-xorg (the DKDE images)
  terminal-comparison could not be installed (test machine). Not built.
