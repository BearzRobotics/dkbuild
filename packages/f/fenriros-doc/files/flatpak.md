# Flatpak and Flathub

Flatpak runs desktop applications from [Flathub](https://flathub.org) in a sandbox: software that is not packaged here, such as Steam. The desktop images and
desktop packages include it, with Flathub already set up.

```sh
flatpak search krita
flatpak install flathub com.github.PintaProject.Pinta
flatpak run com.github.PintaProject.Pinta
flatpak list
flatpak update
flatpak uninstall com.github.PintaProject.Pinta
```

On a system without a desktop: `apk add flatpak`.

Sandboxed applications reach your files, clipboard, links and notifications through the desktop's portals. Screen capture and screen sharing are not
available yet under DKDE.
