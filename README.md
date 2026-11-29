# krunner-claude

A KRunner plugin for KDE Plasma 6 that sends a prompt from KRunner straight to the
[Claude desktop app](https://claude.ai/download) on Linux.

```
clo create a poetry      # latest Opus
cls create a poetry      # latest Sonnet
clh create a poetry      # latest Haiku
cl  create a poetry      # app default
```

## Modes

The plugin has two modes, set with `KRUNNER_CLAUDE_MODE` (or the `MODE` line at the top of
`krunner-claude`):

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

On Arch / CachyOS:

```bash
sudo pacman -S python-dbus python-gobject ydotool
```

```bash
systemctl --user enable --now ydotool.service
```

## Install

```bash
git clone https://github.com/tunamert0/krunner-claude.git
```

```bash
cd krunner-claude && ./install.sh
```

Open KRunner (Alt+Space) and type `cl write a short poem`.

For code mode, log the CLI in once (in a real terminal):

```bash
claude /login
```

## Settings

Environment variables (or edit the defaults at the top of `krunner-claude`, then re-run
`./install.sh`):

| Variable | Default | Meaning |
|---|---|---|
| `KRUNNER_CLAUDE_MODE` | `chat` | `chat` or `code` |
| `KRUNNER_CLAUDE_SEND_TIMES` | `1.0,1.15,…,3.2` | Seconds after opening the Chat at which Enter is pressed |
| `KRUNNER_CLAUDE_COLD_START_DELAY` | `10` | Extra wait when the app wasn't running yet |
| `KRUNNER_CLAUDE_DIR` | `~/Documents/Claude` | Working folder for code mode |
| `KRUNNER_CLAUDE_PERMISSION_MODE` | `acceptEdits` | Claude Code permission mode for code mode |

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

Not affiliated with or endorsed by Anthropic.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
