# Flatpak and Flathub

Flatpak (package `flatpak`, 1.18) runs desktop applications from Flathub in a sandbox, for software that is not packaged here (Steam and others). It is in
`dkde-devel` from the next ISO set; before that: `apk add flatpak`.

## What the package sets up

- Flathub is the default remote: `/etc/flatpak/remotes.d/flathub.flatpakrepo`. The system installation is `/var/lib/flatpak`, owned by the helper user `_flatpak`
  (created by the package). `bubblewrap`, `xdg-dbus-proxy`, `ostree`, `dconf` and `appstream` come with it.
- The portals (`xdg-desktop-portal` and its GTK backend, part of the dkde packages) let a sandboxed app open files, save, use the clipboard, open links, show
  notifications and read the colour scheme. Screenshot and ScreenCast are not offered yet (no backend for the dkde compositor).

## Use

```
flatpak install flathub com.github.PintaProject.Pinta
flatpak run com.github.PintaProject.Pinta
flatpak list
flatpak update
```

## Checked

- 2026-12-02, GMKtec G3S, `dkde-devel-20261202-0749` + `apk add flatpak` (28 packages, from the build PC's repository): `flatpak --version`, the `flathub` remote,
  Pinta installed and run (open, save, copy text in and out all worked), Steam installed and run (signed in, updated; a native Linux game played well).
- Portals from inside the sandbox (2026-12-02): `OpenURI`, `Notification` and `Settings` answered; the interface list is in `docs/bug-data/` notes and the
  request in `docs/requests-2026-12-02-dkde-games.md`.
- Does not work yet: a Proton game (Fable, through Xwayland) opened but the mouse did not work, and the compositor later aborted when the TV's HDMI output was
  removed (the compositor has no pointer-constraints or relative-pointer protocol; see `docs/requests-2026-12-02-dkde-games.md`).
