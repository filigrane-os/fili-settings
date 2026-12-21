# Réglages (`fili-settings`)

Réglages gathers the settings of Filigrane in one window. It keeps no setting of its own: each pane reads and changes a setting through the command that owns it.
- Read with the command line: `fili-settings get PANE` prints what a pane shows as JSON (appearance, language, energy, updates).
- Change only what the user asked for: `fili-settings set SETTING VALUE` (or the same `set-*` action of an open window through `fili-settings ctl action`). Settings: `set-theme ID` (`fili-theme list`), `set-mode dark|light`, `set-accent NAME`, `set-window-part header|footer|attention on|off|default`, `set-font FAMILY|default` (`fili-theme fonts`), `set-app-icons theme|original`, `set-brightness 1-100`, `set-night-light off|auto|on`, `set-keyboard-backlight 0-100`, `set-language CODE|system`, `set-power-mode power-saver|balanced|performance`, `set-idle ac|battery LOCK SCREEN_OFF SLEEP` (seconds, 0 = never), `set-update-channel stable|test|dev`, `set-auto-update on|off`, `set-auto-update-option frequency daily|weekly` or `idle|on_battery|notify true|false`.
- A value the window could not choose is refused before anything runs; the reason comes back on standard error (or `{"ok":false,"error":...}` from ctl).
- Changing the update channel and turning automatic updates on ask for the administrator password: the system asks it, never supply it, and say so to the user before. Recommend the stable channel unless the user wants to test.
- `fili-settings ctl [--pid PID] action show-pane PANE` opens a pane in the window, `search TEXT` searches; `state` says which pane is open, what it shows, whether a change runs and the last failure.
- Storage & Sync is a placeholder: nothing can be set there yet.
