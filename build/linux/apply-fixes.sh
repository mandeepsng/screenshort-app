#!/bin/bash
# Track-360 self-heal: reapplies the Linux screenshot-capture prerequisites
# that can drift after install:
#   - autostart entry removed or disabled ("Hidden=true" per-user override)
#   - Wayland re-enabled in GDM3 (e.g. after a gdm3 package upgrade resets
#     /etc/gdm3/custom.conf to its maintainer default)
#   - scrot uninstalled
#
# Installed to /usr/local/lib/track-360/apply-fixes.sh by
# build/linux/after-install.sh (which embeds this same content via heredoc -
# keep the two in sync, see the note there), and run both once at install
# time and once at every subsequent boot, as root, via the
# track-360-selfheal.service systemd unit (WantedBy=multi-user.target).
# A boot-time check is what actually matters here since GDM only reads the
# Wayland on/off setting when starting a new login session. Every action
# taken is logged to syslog under the "track-360-selfheal" tag
# (`journalctl -t track-360-selfheal`) so drift (or repeated tampering) is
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

# 2. Per-user autostart override — GNOME's "Startup Applications" tool (and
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

exit 0
