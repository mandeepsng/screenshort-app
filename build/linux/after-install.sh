#!/bin/bash
# Runs automatically after `apt install ./track-360....deb` / `dpkg -i`.
#
# NOTE: electron-builder/fpm's "afterInstall" only packages the *content* of
# this file as the postinst maintainer script - it does not also ship any
# sibling files from build/linux/ alongside it. So the self-heal logic is
# embedded below via heredoc rather than copied from apply-fixes.sh. Keep
# this block in sync with build/linux/apply-fixes.sh (which is kept as a
# separate file purely so it can be read/tested on its own).
set -e

LIB_DIR="/usr/local/lib/track-360"
FIX_SCRIPT="$LIB_DIR/apply-fixes.sh"
SYSTEMD_DIR="/etc/systemd/system"

mkdir -p "$LIB_DIR"
cat > "$FIX_SCRIPT" <<'FIXSCRIPT_EOF'
#!/bin/bash
# Track-360 self-heal: reapplies the Linux screenshot-capture prerequisites
# that can drift after install:
#   - autostart entry removed or disabled ("Hidden=true" per-user override)
#   - Wayland re-enabled in GDM3 (e.g. after a gdm3 package upgrade resets
#     /etc/gdm3/custom.conf to its maintainer default)
#   - scrot uninstalled
#   - tray icon library (libappindicator) missing
#
# Run both once at install time and once at every subsequent boot (as root,
# via the track-360-selfheal.service systemd unit - Wayland's on/off state is
# only actually read at login, so a boot-time check is what matters). Every
# action taken is logged to syslog under the "track-360-selfheal" tag
# (journalctl -t track-360-selfheal) so drift (or repeated tampering) is
# visible to whoever administers the machine.
set -u

LOG_TAG="track-360-selfheal"
log() { logger -t "$LOG_TAG" "$1"; }

# 1. System-wide autostart entry
AUTOSTART_FILE="/etc/xdg/autostart/track-360.desktop"
if [ ! -f "$AUTOSTART_FILE" ]; then
  mkdir -p "$(dirname "$AUTOSTART_FILE")"
  cat > "$AUTOSTART_FILE" <<'EOF'
[Desktop Entry]
Type=Application
Name=Track-360
Exec=/usr/bin/rvsdesktime
Terminal=false
EOF
  chmod 644 "$AUTOSTART_FILE"
  log "recreated missing autostart entry at $AUTOSTART_FILE"
fi

# 2. Per-user autostart override - GNOME's "Startup Applications" tool (and
#    similar DE settings apps) disable an autostart entry per-user by writing
#    Hidden=true into ~/.config/autostart/<name>.desktop, without touching the
#    system-wide file above, so it must be checked separately.
for user_home in /home/*; do
  [ -d "$user_home" ] || continue
  override="$user_home/.config/autostart/track-360.desktop"
  if [ -f "$override" ] && grep -qi '^Hidden=true' "$override"; then
    rm -f "$override"
    log "removed per-user autostart override (Hidden=true) at $override"
  fi
done

# 3. Wayland must be off for scrot (X11-only) to capture the screen at all
GDM_CONF="/etc/gdm3/custom.conf"
if [ -f "$GDM_CONF" ] && ! grep -q "^[[:space:]]*WaylandEnable[[:space:]]*=[[:space:]]*false" "$GDM_CONF"; then
  if grep -q "^[[:space:]]*WaylandEnable[[:space:]]*=" "$GDM_CONF"; then
    sed -i 's/^[[:space:]]*WaylandEnable[[:space:]]*=.*/WaylandEnable=false/' "$GDM_CONF"
  elif grep -q "^[[:space:]]*#[[:space:]]*WaylandEnable[[:space:]]*=" "$GDM_CONF"; then
    sed -i 's/^[[:space:]]*#[[:space:]]*WaylandEnable[[:space:]]*=.*/WaylandEnable=false/' "$GDM_CONF"
  elif grep -q "^\[daemon\]" "$GDM_CONF"; then
    sed -i '/^\[daemon\]/a WaylandEnable=false' "$GDM_CONF"
  else
    printf '\n[daemon]\nWaylandEnable=false\n' >> "$GDM_CONF"
  fi
  log "Wayland had drifted back on in $GDM_CONF - reset to WaylandEnable=false (takes effect on next login/reboot)"
fi

# 4. scrot must be installed for screenshot capture to work at all
if ! command -v scrot >/dev/null 2>&1; then
  log "scrot is missing - attempting to reinstall"
  if command -v apt-get >/dev/null 2>&1; then
    if DEBIAN_FRONTEND=noninteractive apt-get install -y scrot >/tmp/track-360-selfheal-apt.log 2>&1; then
      log "scrot reinstalled successfully"
    else
      log "failed to reinstall scrot automatically - see /tmp/track-360-selfheal-apt.log (apt may be locked; will retry at next boot)"
    fi
  else
    log "apt-get not found - cannot auto-reinstall scrot on this distro"
  fi
fi

# 5. Tray icon library (libappindicator) must be present for the menu-bar
#    icon to render. The .deb's own dependency list already offers either
#    package name via "libappindicator3-1 | libayatana-appindicator3-1" so
#    apt picks whichever exists for this release at install time - but check
#    again here in case it was later removed, or a manual `dpkg -i` (without
#    apt) skipped dependency resolution entirely.
if ! dpkg -s libappindicator3-1 >/dev/null 2>&1 && ! dpkg -s libayatana-appindicator3-1 >/dev/null 2>&1; then
  # Ubuntu 20.04+/Debian 11+ ship libayatana-appindicator3-1; older releases
  # (18.04 and earlier) only ever had libappindicator3-1. Pick by VERSION_ID
  # instead of always trying the newer name first, so this doesn't fail on
  # older LTS releases that genuinely don't have it.
  INDICATOR_PKG="libayatana-appindicator3-1"
  if [ -f /etc/os-release ]; then
    . /etc/os-release
    case "${ID:-}:${VERSION_ID:-}" in
      ubuntu:14.*|ubuntu:16.*|ubuntu:18.*|debian:8|debian:9|debian:10)
        INDICATOR_PKG="libappindicator3-1"
        ;;
    esac
  fi
  log "tray icon library missing - installing $INDICATOR_PKG for this OS version (${ID:-unknown} ${VERSION_ID:-?})"
  if command -v apt-get >/dev/null 2>&1; then
    if DEBIAN_FRONTEND=noninteractive apt-get install -y "$INDICATOR_PKG" >/tmp/track-360-selfheal-apt.log 2>&1; then
      log "$INDICATOR_PKG installed successfully"
    else
      log "failed to install $INDICATOR_PKG automatically - see /tmp/track-360-selfheal-apt.log (apt may be locked; will retry at next boot)"
    fi
  else
    log "apt-get not found - cannot auto-install $INDICATOR_PKG on this distro"
  fi
fi

exit 0
FIXSCRIPT_EOF
chmod 755 "$FIX_SCRIPT"

cat > "$SYSTEMD_DIR/track-360-selfheal.service" <<'EOF'
[Unit]
Description=Track-360 self-heal (autostart / Wayland / scrot / tray)
After=network.target

[Service]
Type=oneshot
ExecStart=/usr/local/lib/track-360/apply-fixes.sh

[Install]
WantedBy=multi-user.target
EOF

if command -v systemctl >/dev/null 2>&1; then
  systemctl daemon-reload || true
  # --now both enables it for every future boot AND runs it immediately, so
  # a fresh install is fixed right away without waiting for a reboot.
  systemctl enable --now track-360-selfheal.service || true
  echo "Track-360: self-heal service installed and enabled (runs at every boot, see 'journalctl -t track-360-selfheal')"
else
  echo "Track-360: systemctl not found - running self-heal once manually instead" >&2
  "$FIX_SCRIPT" || true
fi

exit 0
