#!/bin/bash
# Runs automatically after Track-360 is uninstalled (apt remove / dpkg -r).
# Cleans up everything after-install.sh set up: the self-heal service,
# its script, and the autostart entry.
# Note: intentionally does not re-enable Wayland in /etc/gdm3/custom.conf,
# since that's a system-wide display-server setting other apps may now rely on.
set -e

if command -v systemctl >/dev/null 2>&1; then
  systemctl disable --now track-360-selfheal.service >/dev/null 2>&1 || true
fi

rm -f /etc/systemd/system/track-360-selfheal.service
rm -rf /usr/local/lib/track-360
rm -f /etc/xdg/autostart/track-360.desktop

if command -v systemctl >/dev/null 2>&1; then
  systemctl daemon-reload || true
fi

exit 0
