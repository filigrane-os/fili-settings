# Changelog

## 0.1.0 (2026-12-21)

- The window: a grid of panes by category (Personal, Hardware, Network, System), Back / Forward, Show All (Ctrl+L), search
  (Ctrl+F); a change applies at once and the footer says it happened or why it did not. One window per session:
  `fili-settings --pane PANE` shows that pane in the window already open.
- Personal: Appearance (`fili-theme`: theme, light or dark, accent, system font, application icons, parts of the
  windows), Language (`fili-lang`), Region (`fili-region`), Wallpaper (`wallpaper`), Notifications
  (`fili-shell notification`), Default Apps (`fili-defaults`), Assistant (`fili-assistant`).
- Hardware: Energy (`fili-power-profile`, `bar-toggle idle`), Sound (`fili-sound`), Bluetooth (`fili-bt`), Keyboard
  (`fili-keyboard`, keyboard backlight), Displays (scale, layouts kept, brightness, night light).
- Network: Wi-Fi (`fili-net`), Firewall (`fili-firewall`).
- System: Updates (`fili-update channel|auto`), Lock Screen (`fili-lock-auth`), Login Items (`fili-login`), Workspaces
  (`fili-app-output`), About This Computer (`fili-about`); Storage & Sync is a placeholder.
- A pane whose command is not installed names it and says to run `./bootstrap.sh`.
- `fili-settings get PANE` and `set SETTING VALUE`, the same changes as the `set-*` actions of `fili-settings ctl`;
  `power` and `display`, the page ids of the Settings window of the shell, name the panes Energy and Displays.
