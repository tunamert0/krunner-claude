#!/usr/bin/env bash
# Installs the Claude KRunner plugin for the current user.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
bin="$HOME/.local/bin/krunner-claude"

install -Dm755 "$here/krunner-claude" "$bin"

install -Dm644 /dev/stdin "$HOME/.local/share/krunner/dbusplugins/plasma-runner-claude.desktop" <<EOF
[Desktop Entry]
Name=Claude
Comment=Send a prompt to Claude (clo = Opus, cls = Sonnet, clh = Haiku, cl = prefill only)
Icon=claude-desktop
X-KDE-ServiceTypes=Plasma/Runner
Type=Service
X-KDE-PluginInfo-Name=krunner_claude
X-KDE-PluginInfo-EnabledByDefault=true
X-Plasma-API=DBus
X-Plasma-DBusRunner-Service=org.kde.krunner_claude
X-Plasma-DBusRunner-Path=/runner
X-Plasma-Request-Actions-Once=true
X-Plasma-Runner-Syntaxes=clo :q:,cls :q:,clh :q:,cl :q:
EOF

install -Dm644 /dev/stdin "$HOME/.local/share/dbus-1/services/org.kde.krunner_claude.service" <<EOF
[D-BUS Service]
Name=org.kde.krunner_claude
Exec=$bin
EOF

# make the session bus see the new activatable service
gdbus call --session -d org.freedesktop.DBus -o /org/freedesktop/DBus \
  -m org.freedesktop.DBus.ReloadConfig >/dev/null 2>&1 || true

# restart krunner so it picks up the new plugin
kquitapp6 krunner 2>/dev/null || true
echo "Installed. Open KRunner and type: clo write a short poem"
