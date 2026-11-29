# krunner-claude

A KRunner plugin for KDE Plasma 6 that sends a prompt from KRunner straight to the
[Claude desktop app](https://claude.ai/download) on Linux.

```
clo create a poetry      # latest Opus
cls create a poetry      # latest Sonnet
clh create a poetry      # latest Haiku
cl  create a poetry      # app default
```

Everything can be set from a settings page: **System Settings → Plasma Search → Claude →
Configure** (mode, Chat send timing, Code mode folder and permissions). See [Settings](#settings).

## Modes

The plugin has two modes, chosen on its settings page (see [Settings](#settings)):

| | `chat` (default) | `code` |
|---|---|---|
| Where it lands | A new Chat in the Claude app | A Code session in the Claude app |
| Sends automatically | Yes, ~1.4 s after launch | Yes |
| Model selection | No: uses whatever Chat last used | Yes: `clo` / `cls` / `clh` |
| When the app opens | Right away | Once Claude has finished the answer |

**Why no model selection in Chat?** The app's `claude://` Chat link only accepts the prompt
text, so the model can't be chosen from outside. The app also ignores Enter for about 1.3 s
after a prompt arrives from a link (it shows a "Use caution" banner), which is why sending
isn't instant.

**How code mode works:** it runs the prompt with the Claude Code CLI on the chosen model, then
opens the finished session in the app with `claude://resume`.

## Requirements

- KDE Plasma 6 (KRunner) on Wayland or X11
- Claude desktop app for Linux (registers the `claude://` URL handler)
- Python 3 with `dbus-python` and `PyGObject`
- Chat mode: [`ydotool`](https://github.com/ReimuNotMoe/ydotool) with its service running
  (presses Enter for you), and your user allowed to write to `/dev/uinput`
- Code mode: a logged-in Claude Code CLI (`claude` on your `PATH`, or the copy bundled with the
  desktop app under `~/.config/Claude/claude-code/`)
- Settings page (optional): a C++ compiler, Qt 6 and KF6 KCMUtils development files. It's
  compiled by `install.sh`; without them the plugin still works, just without the Configure
  button

### Installing the dependencies

**Arch:**

```bash
sudo pacman -S python-dbus python-gobject ydotool gcc pkgconf qt6-base kcmutils
```

**Debian / Ubuntu:**

```bash
sudo apt install python3-dbus python3-gi ydotool \
  g++ pkg-config qt6-base-dev qt6-base-dev-tools libkf6kcmutils-dev libkf6config-dev libkf6coreaddons-dev
```

**Fedora (KDE):**

```bash
sudo dnf install python3-dbus python3-gobject ydotool \
  gcc-c++ pkgconf qt6-qtbase-devel kf6-kcmutils-devel kf6-kconfig-devel kf6-kcoreaddons-devel
```

The second line of the Debian and Fedora commands is only needed for the settings page.

Then start the ydotool service:

```bash
systemctl --user enable --now ydotool.service
```

The plugin needs ydotool 1.0 or newer, which uses the `ydotool key 28:1 28:0` syntax. Some
older distro releases (for example Debian 12) ship 0.1.x, which won't work. On some distros
ydotool comes as a system service instead of a user service; in that case use `sudo systemctl enable --now ydotool` and make sure your user can
reach its socket.

## Install

```bash
git clone https://github.com/tunamert0/krunner-claude.git
```

```bash
cd krunner-claude && ./install.sh
```

`install.sh` installs the plugin for your user, and asks for your password to copy the
compiled settings page into the system Qt plugin folder (Plasma only looks for settings pages
there). To skip the settings page, run `./install.sh --no-settings`.

Open KRunner (Alt+Space) and type `cl write a short poem`.

For code mode, log the CLI in once (in a real terminal):

```bash
claude /login
```

## Settings

Open **System Settings → Plasma Search**, find **Claude** and click its **Configure** button:

- **Mode:** Chat (default) or Code
- **Chat: press Enter at:** seconds after the Chat opens when Enter is pressed
  (default `1.0,1.15,1.3,1.45,1.6,1.75,1.9,2.05,2.2,2.4,2.7,3.2`)
- **Chat: extra wait if app is closed:** default 10 s
- **Code: working folder:** default `~/Documents/Claude`
- **Code: Claude may:** allow file edits (default), read only, or plan only

Changes apply to the next prompt; nothing needs restarting. The settings are stored in
`~/.config/krunner-clauderc`, which you can also edit by hand:

```ini
[General]
Mode=chat
SendTimes=1.0,1.15,1.3,1.45,1.6,1.75,1.9,2.05,2.2,2.4,2.7,3.2
ColdStartDelay=10
CodeFolder=~/Documents/Claude
PermissionMode=acceptEdits
```

Environment variables override the file: `KRUNNER_CLAUDE_MODE`, `KRUNNER_CLAUDE_SEND_TIMES`,
`KRUNNER_CLAUDE_COLD_START_DELAY`, `KRUNNER_CLAUDE_DIR`, `KRUNNER_CLAUDE_PERMISSION_MODE`.

## Uninstall

```bash
./uninstall.sh
```

## How it works

- `krunner-claude` is a KRunner D-Bus runner (`org.kde.krunner1`), started on demand by D-Bus
  activation.
- Chat mode opens `claude://claude.ai/new?surface=chat&q=<prompt>`, asks KWin to focus the
  Claude window, and presses Enter with `ydotool`, retrying until the app accepts it.
- Code mode runs `claude -p <prompt> --model <model>` and then opens
  `claude://resume?session=<id>`.
- The Configure button comes from `kcm/`, a small Qt Widgets settings module (KCModule)
  built by `kcm/build.sh` with g++ and moc, no CMake needed.

Not affiliated with or endorsed by Anthropic.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
