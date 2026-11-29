<p align="center"><img src="docs/logo.png" width="128" alt="Claude Prompt Launcher logo"></p>

# Claude Prompt Launcher for KRunner

A KRunner plugin for KDE Plasma 6 that sends a prompt from KRunner straight to the
[Claude desktop app](https://claude.ai/download) on Linux. (Repository name: `krunner-claude`.)

![KRunner showing "Ask Claude: write a haiku about autumn"](docs/krunner.png)

Open KRunner (<kbd>Alt</kbd>+<kbd>Space</kbd>), type a keyword and your prompt, press <kbd>Enter</kbd>:

| Keyword | Example | Model |
|---|---|---|
| `cl` | `cl write a haiku about autumn` | Whatever the app last used |
| `clo` | `clo explain how black holes form` | Latest Opus |
| `cls` | `cls summarize the plot of Hamlet` | Latest Sonnet |
| `clh` | `clh translate "good morning" into Turkish` | Latest Haiku |

In Chat mode (the default) all four keywords do the same thing and use the app's last model;
picking Opus / Sonnet / Haiku only works in Code mode.

Everything can be set from a settings page: **System Settings → Plasma Search → Claude →
Configure** (mode, Chat send timing, Code mode folder and permissions). See [Settings](#settings).

![The plugin's settings page](docs/settings.png)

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
after a prompt arrives from a link (it shows a "Use caution" banner), and an Enter pressed
during that time restarts the wait. So the plugin presses Enter a few times, about a second
apart, and sending isn't instant.

**Safety:** before every Enter press the plugin asks KWin whether the Claude window is in
front. It brings Claude to the front once; if Claude isn't in front (or you switch to another
window while it's waiting), it stops instead of pressing Enter, so the key can never land in
another app. The prompt then stays filled in for you to send.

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

**Ubuntu:**

```bash
sudo apt install python3-dbus python3-gi ydotool \
  g++ pkg-config qt6-base-dev qt6-base-dev-tools libkf6kcmutils-dev libkf6config-dev libkf6coreaddons-dev
```

**Debian 13 (trixie):** ydotool 1.0 is in `trixie-backports`, so enable backports first:

```bash
echo "deb http://deb.debian.org/debian trixie-backports main" | sudo tee /etc/apt/sources.list.d/backports.list
```

```bash
sudo apt update && sudo apt install -t trixie-backports ydotool
```

```bash
sudo apt install python3-dbus python3-gi \
  g++ pkg-config qt6-base-dev qt6-base-dev-tools libkf6kcmutils-dev libkf6config-dev libkf6coreaddons-dev
```

On Debian testing / unstable, use the Ubuntu command above; ydotool is in the main repository there.

**Fedora (KDE):**

```bash
sudo dnf install python3-dbus python3-gobject ydotool \
  gcc-c++ pkgconf qt6-qtbase-devel kf6-kcmutils-devel kf6-kconfig-devel kf6-kcoreaddons-devel
```

The second line of the Ubuntu, Debian and Fedora commands is only needed for the settings page.
These commands were tested in clean Arch, Ubuntu, Debian 13 and Fedora containers.

Then start the ydotool service.

**Arch, Ubuntu, Debian** ship it as a user service:

```bash
systemctl --user enable --now ydotool.service
```

**Fedora** ships it as a system service running as root, whose socket only root can use. Tell
it to create the socket where your user's ydotool looks for it, owned by you:

```bash
sudo mkdir -p /etc/systemd/system/ydotool.service.d && printf '[Service]\nExecStart=\nExecStart=/usr/bin/ydotoold --socket-path=/run/user/%s/.ydotool_socket --socket-own=%s:%s\n' "$(id -u)" "$(id -u)" "$(id -g)" | sudo tee /etc/systemd/system/ydotool.service.d/user-socket.conf
```

```bash
sudo systemctl daemon-reload && sudo systemctl enable --now ydotool
```

(The Fedora service setup is based on the package's service file and ydotool's options; it
hasn't been tested on a real Fedora desktop yet.)

The plugin needs ydotool 1.0 or newer, which uses the `ydotool key 28:1 28:0` syntax. Older
distro releases that ship 0.1.x (for example Debian 12) won't work.

## Install

```bash
git clone https://github.com/tunamert0/krunner-claude.git
```

```bash
cd krunner-claude && ./install.sh
```

`install.sh` first checks the requirements. For anything missing it says what it's needed
for, shows the install command for your distro (Arch, Ubuntu, Debian 13, Fedora), and asks
before installing it. It also offers to start the ydotool service. You can run the check on
its own with `./check-deps.sh`.

It then installs the plugin for your user, and asks for your password to copy the compiled
settings page into the system Qt plugin folder (Plasma only looks for settings pages there).

Options: `--no-settings` skips the settings page, `--no-deps-check` skips the requirement
check, `--yes` installs missing requirements without asking.

**From "Get New Plugins…":** Plasma downloads the plugin and runs `install.sh` in a terminal,
so the same check and questions appear there.

Open KRunner (Alt+Space) and type `cl write a short poem`.

For code mode, log the CLI in once (in a real terminal):

```bash
claude /login
```

## Settings

Open **System Settings → Plasma Search**, find **Claude** and click its **Configure** button:

- **Mode:** Chat (default) or Code
- **Chat: press Enter at:** seconds after the Chat opens when Enter is pressed
  (default `1.4,2.4,3.6,5.0`)
- **Chat: extra wait if app is closed:** default 10 s
- **Code: working folder:** default `~/Documents/Claude`
- **Code: Claude may:** allow file edits (default), read only, or plan only

Changes apply to the next prompt; nothing needs restarting. The settings are stored in
`~/.config/krunner-clauderc`, which you can also edit by hand:

```ini
[General]
Mode=chat
SendTimes=1.4,2.4,3.6,5.0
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
