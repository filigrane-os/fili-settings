# Changelog

## 0.4.0 (2027-01-02)

- Displays: the drawing of the screens is back. Drag a screen to move it (or Tab and the arrow keys), then Apply.
- Displays: resolution, refresh rate, rotation, variable refresh rate and turning a screen on or off, for the chosen screen.
  A resolution, a rotation or a screen turned off goes back after 15 seconds unless it is confirmed, even when the window
  was closed. Arrange… is gone: it opened a panel of the bar that has none of these settings.
- Displays: a layout kept for these screens follows the changes made here.

## 0.3.3 (2027-01-01)

- Menus: one taller than the window scrolls, a submenu without room beside its menu takes its place with a row to go back,
  and the arrow keys skip separators and unavailable entries in submenus too (fili-ui kit v0.46.0).

## 0.3.2 (2026-12-29)

- The controls no longer blink when a setting is changed: they are greyed out only when the change lasts, and never for a level (brightness, volume) or the mute. A setting chosen meanwhile is applied right after.
- The volume no longer jumps back to the old level before showing the new one.

## 0.3.1 (2026-12-28)

- A change no longer leaves the window busy, with every setting greyed out, when its command leaves a program running (choosing a wallpaper).
- A level slider (brightness, volume) no longer jumps back to the old level before showing the new one.

## 0.3.0 (2026-12-27)

- Themes may bring ornaments ([decor] of the theme file, see the noel theme): snow, a frame and figures around the window, in the sidebar, on dialogs and buttons. A window that is already open takes them, and gives them back, when the theme changes. Nothing changes under a theme without them (fili-ui kit v0.43.1).

## 0.2.0 (2026-12-22)

- Panes applications declare: a file `shell/settings/<id>.toml` (in `/usr/share/filigrane`, `/usr/local/share/filigrane`
  or `~/.local/share/filigrane`) adds a pane to the grid, under Applications or the category it names, with switches,
  choices, buttons, notes and lists that run the commands of the application (docs/api.md "Settings"). A file with the
  id of a pane of Réglages replaces it. `fili-settings lint` and `scripts/fili-settings-lint` check such files;
  `fili-settings ctl` changes their rows with `set:<pane>.<row>`. Passerelle, Quai, Casier, Aéroport and Arrivage
  (Updates) come this way.
- Lock Screen: Draw… and Add… open the lock screen setup of the shell (`fili-shell lock-setup`), where the sign is drawn
  and a finger added; the pane reads its state again when the window comes back to the front.
- What the Settings window of the shell had and Réglages lacked: folders of themes, sounds and wallpapers, saved display
  layouts, Identify and Side by Side, a program of your own as a default application or an editor; removing a theme's
  changes asks first.
- `files` and `term`, the page ids of the shell, name the panes of Casier and Aéroport.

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
