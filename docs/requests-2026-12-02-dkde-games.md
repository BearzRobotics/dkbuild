# For dkde: games under Proton (2026-12-02, test machine GMKtec G3S, Intel N95, HDMI TV, USB optical mouse)

Setup: dkde-devel-20261202-0749 installed, dkde-compositor 0.3.9_rc1, Steam as a Flatpak (system install, Flathub). Data: docs/bug-data/2026-12-02-g3s-steam/.

## What worked
- Steam signs in and updates. A native Linux game played well.
- Flatpak apps (Pinta) open, save and copy through the portals (FileChooser, clipboard); OpenURI, Notification and Settings answer.

## What did not (the user's words: "Fable opened (uses proton) but the mouse didn't work", and "alt tab didn't work to get out of fable", so the machine was rebooted)
1. **No pointer constraints and no relative pointer in dkde-compositor.** Neither `wlr_pointer_constraints_v1_create` nor `wlr_relative_pointer_manager_v1_create`
   appears in src/compositor or in the installed binary (the binary does create xdg-output, cursor-shape, fractional-scale, viewporter, idle-notify and Xwayland).
   Games that grab the mouse (mouse-look, most Unity and Unreal titles, anything SDL runs in relative mode; Proton runs them in Xwayland) need both:
   without them the pointer is not captured or does not move the camera. This is the likely cause of "the mouse didn't work". Also absent:
   `zwp_keyboard_shortcuts_inhibit_manager_v1` (a game cannot ask for the keyboard, which matters for Alt+Tab handling), `xdg_activation_v1` (apps cannot ask to be
   raised, launchers and notification clicks), output power management and pointer gestures.
2. **The compositor aborted** (session.log: `dkde-session: dkde-compositor exited with status 134 after 3387 s`), right after the TV's HDMI output was removed:
   `'HDMI-A-1' disconnected` / `output HDMI-A-1 removed`, then
   `Assertion failed: wl_list_empty(&output->events.bind.listener_list) (types/output/output.c: wlr_output_finish: 401)`.
   The log shows HDMI-A-1 removed six times in that session (00:07, 00:14, 00:39, 00:45, 00:50, 00:56 session time, so the TV or the link drops regularly);
   the first five were survived, the sixth aborted. So it is a race or depends on which client is bound at that moment.
   This is the assertion already seen on 2026-12-01 (docs/requests-2026-12-01-dkinstaller-dklilo.md, "compositor assertion"). A client still holds a bound wl_output
   when the output goes away; a game changing the video mode or the TV re-detecting over HDMI removes and re-adds the output. When the compositor is gone the
   screen is dead and no key works, which looks like "Alt+Tab did not work". Not proven that this is what the user saw: the timing fits (crash 18:23:06, reboot 18:38).
   Wanted: survive an output removal with clients bound (destroy the bound resources first, or keep the last output alive), and keep the session when the
   only output goes away.
3. Xwayland logs `xkbcomp: Unsupported maximum keycode 709, clipping. X11 cannot support keycodes above 255.` (harmless warnings, noted).

## Tests that would show it
- A client that binds `zwp_pointer_constraints_v1` and `zwp_relative_pointer_manager_v1` (wayland-info lists the globals; `weston-simple-*` or an SDL test with
  SDL_HINT_MOUSE_RELATIVE_MODE_WARP off) locks the pointer and receives relative motion.
- Unplug and replug the HDMI cable (or turn the TV off and on) with a Flatpak and a GTK app open: the compositor keeps running.

## Update (2026-12-02): dkde 0.3.9-rc2 answers these

The release notes of dkde 0.3.9-rc2 list the findings above as fixed: games can grab the mouse (the compositor now offers the protocols), and a screen unplugged with windows open no longer takes the compositor
down, as well as Wi-Fi in Settings, polkit prompts and Services on dinit. Not tested here until the rc2 packages are built and run on the test machine: play the same Proton game, unplug the HDMI cable with
windows open. The PipeWire autostart is still ours (patches/autostart-pipewire.patch in dkde-compositor; it applies to rc2).
