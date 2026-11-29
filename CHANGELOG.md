# Changelog

## 1.2.1

- `install.sh` now checks the requirements first (Python D-Bus modules, ydotool and its
  service, build tools for the settings page, the Claude app). For anything missing it
  explains what it's for, shows the command for Arch, Ubuntu, Debian 13 or Fedora, and asks
  before installing. Without the required Python modules it stops instead of installing a
  plugin that silently does nothing.
- New `check-deps.sh` to run the check on its own; new `--no-deps-check` and `--yes` options.

## 1.2.0

- Safer Chat mode: Enter is only pressed while the Claude window is in front. Claude is
  brought to the front once; if you switch to another window, the plugin stops instead of
  pulling focus back or pressing Enter in the wrong app.
- Enter is pressed at 1.4, 2.4, 3.6 and 5.0 s (was every 0.15 s). The app restarts its
  "Use caution" wait when Enter is pressed too early, so rapid presses never got through.
- Detects whether the Claude app is running by its window or process name, not a fixed
  install path, so the extra cold-start wait only happens when the app is really closed.
- Shorter result text in KRunner ("New Chat") so it isn't cut off.
- Log file at `~/.cache/krunner-claude.log` for troubleshooting.
- `install.sh` / `uninstall.sh` now restart the plugin's background process reliably.
- Settings page: wider hint text and updated timing explanation.
- README: screenshots, example table, safety notes; separate Ubuntu and Debian instructions
  (Debian 13 gets ydotool from trixie-backports), Fedora ydotool service setup. Install
  commands tested on Arch, Ubuntu, Debian 13, Fedora.

## 1.1.0

- Settings page in System Settings → Plasma Search → Claude → Configure.
- Settings stored in `~/.config/krunner-clauderc`.
- README: Debian/Ubuntu and Fedora dependencies.

## 1.0.0

- First release: `cl` / `clo` / `cls` / `clh` in KRunner, Chat mode and Code mode.
