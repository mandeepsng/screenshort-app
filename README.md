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

### .AppImage (manual setup still required)

AppImages have no install/uninstall hooks, so the steps below must still be run by hand on each machine:

```
chmod a+x ./Track-360_<version>.AppImage
./Track-360_<version>.AppImage
```

1. Install scrot: `sudo apt-get install scrot`
2. Create the autostart entry:

   ```bash
   #!/bin/bash
   DESKTOP_FILE_CONTENT="[Desktop Entry]
   Type=Application
   Name=Track-360
   Exec=/usr/bin/rvsdesktime
   Terminal=false"
   FILE_PATH="/etc/xdg/autostart/track-360.desktop"
   echo "$DESKTOP_FILE_CONTENT" | sudo tee "$FILE_PATH" > /dev/null
   ```

3. Disable Wayland so `scrot` can capture the screen:

   ```bash
   sudo nano /etc/gdm3/custom.conf
   # change (or add under [daemon]):
   #   WaylandEnable=false
   ```

   Then reboot.

Prefer the `.deb` package where possible — it does all three of these automatically.
