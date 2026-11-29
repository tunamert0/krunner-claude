#!/usr/bin/env bash
# Removes the Claude KRunner plugin for the current user.
set -euo pipefail
pkill -f "^/usr/bin/python3 $HOME/.local/bin/krunner-claude\$" 2>/dev/null || true
rm -f "$HOME/.local/bin/krunner-claude" \
      "$HOME/.local/share/krunner/dbusplugins/plasma-runner-claude.desktop" \
      "$HOME/.local/share/dbus-1/services/org.kde.krunner_claude.service"
gdbus call --session -d org.freedesktop.DBus -o /org/freedesktop/DBus \
  -m org.freedesktop.DBus.ReloadConfig >/dev/null 2>&1 || true
kquitapp6 krunner 2>/dev/null || true
echo "Uninstalled."
