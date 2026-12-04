## Linux install

### .deb (recommended — setup is now automatic)

```
sudo apt install ./track-360_<version>_amd64.deb
```

As of the `build/linux/after-install.sh` maintainer script, installing the `.deb` package **automatically**:

1. Installs `scrot` (declared as a package dependency in `package.json`'s `build.deb.depends`) — screenshot capture shells out to `scrot`, which only works on **X11** sessions.
2. Registers the autostart entry at `/etc/xdg/autostart/track-360.desktop` so Track-360 launches on login.
3. Disables Wayland in `/etc/gdm3/custom.conf` (sets `WaylandEnable=false`), if GDM3 is present, since `scrot` cannot capture the screen at all under Wayland — this was previously a manual step and is the most common reason screenshot capture silently worked on some Linux machines but not others.
4. Installs and enables a `track-360-selfheal` systemd **service** (`build/linux/apply-fixes.sh`) that re-checks and reapplies all three of the above **on every boot**, as root — so if any of them drift afterwards (a `gdm3` package upgrade resets `custom.conf`, someone disables the autostart entry via the desktop's "Startup Applications" tool, `scrot` gets removed, etc.), it's fixed again at the next boot instead of staying silently broken. Every fix it applies is logged to syslog: `journalctl -t track-360-selfheal`.

**A reboot or re-login is required** after installing for the Wayland change to take effect.

Uninstalling (`sudo apt remove track-360`) removes the autostart entry and the self-heal service via `build/linux/after-remove.sh`, but intentionally leaves the Wayland setting as-is since other apps on the machine may now depend on the X11 session.

### .AppImage (needed for auto-update — see note below)

**One-time prerequisite on Ubuntu 22.04+:** AppImage's own runtime needs `libfuse2` installed on the machine just to *launch* at all — without it the AppImage exits immediately with "AppImages require FUSE to run" before any of Track-360's own code even runs, so this can't be fixed by the app itself. Install it once per machine:

```
sudo apt install libfuse2t64 || sudo apt install libfuse2
```

(Ubuntu 24.04+ uses the `libfuse2t64` package name; older releases use `libfuse2` — the command above tries the newer name first and falls back automatically. This has been confirmed to still be required as of electron-builder 26's AppImage runtime — there is no bundling workaround.)

Then:

```
chmod a+x ./Track-360_<version>.AppImage
./Track-360_<version>.AppImage
```

On first run, Track-360 now sets up `scrot` (prompting once via a GUI password prompt if it's missing) and its own login autostart entry **by itself** — no manual steps needed for those anymore, unlike earlier versions.

Wayland still needs to be disabled by hand for screenshot capture to work (same as the `.deb` path's step 3 above) — that one still needs root and isn't automated for AppImage installs:

```bash
sudo nano /etc/gdm3/custom.conf
# change (or add under [daemon]):
#   WaylandEnable=false
```

Then reboot.

**Why use AppImage at all, given `.deb` is more automated:** only the AppImage format supports Track-360's auto-update mechanism (`electron-updater`) — a `.deb` install has to be manually re-downloaded and reinstalled for every new version. Use `.deb` for machines you'll update by hand (e.g. via your own device-management process); use `.AppImage` (plus the one-time `libfuse2` install) for machines that should pick up new versions automatically.
