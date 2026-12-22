# Réglages (fili-settings)

The settings of [Filigrane](https://github.com/filigrane-os/filigrane) in one window, like the System Preferences of
Mac OS X: a grid of panes by category, Back / Forward, Show All (Ctrl+L) and a search field (Ctrl+F).

Réglages keeps no setting of its own. Each pane reads a setting from the command that owns it and changes it through
that same command, so the bar, a terminal, Lia and this window always agree:

| Category | Pane | Through |
|---|---|---|
| Personal | Appearance | `fili-theme` (theme, light or dark, accent, font, application icons, parts of the windows) |
| | Language, Region | `fili-lang`, `fili-region` |
| | Wallpaper | `wallpaper`, `~/.local/share/wallpapers` |
| | Notifications | `fili-shell notification settings\|set` |
| | Default Apps, Assistant | `fili-defaults`, `fili-assistant` |
| Hardware | Energy | `fili-power-profile`, `bar-toggle idle` |
| | Sound, Bluetooth, Keyboard | `fili-sound`, `fili-bt`, `fili-keyboard`, `brightnessctl` |
| | Displays | `niri msg outputs`, `display-save`, `brightnessctl`, `bar-toggle night` |
| Network | Wi-Fi, Firewall | `fili-net`, `fili-firewall` |
| System | Updates | `fili-update channel\|auto` |
| | Lock Screen, Login Items | `fili-lock-auth`, `fili-login` |
| | Workspaces, About This Computer | `fili-app-output`, `fili-about` |
| | Storage & Sync | (placeholder) |

A pane whose command is not installed names it and says to run `./bootstrap.sh`. The update channel and turning
automatic updates on ask for the administrator password (the system asks it).

The same from a terminal:

    fili-settings get PANE                what a pane shows, as JSON
    fili-settings set SETTING VALUE...    set-theme ID, set-mode dark|light, set-language fr, set-power-mode balanced…
    fili-settings ctl [--pid PID] action NAME [ARG] | state | actions

`fili-settings --pane energy` opens the window on a pane (or shows it in the window already open).

## Weight

Measured on the real window (real commands, not the fakes) under niri, after it settled. CPU at rest over
30 s; "busy" = switching between four panes once a second. PSS shares the Qt libraries with the other Qt processes.

| Version | CPU at rest | CPU busy | PSS | Private | RSS | Notes |
|---|---:|---:|---:|---:|---:|---|
| 0.1.0 | 0 % | ~2 % | 87 MiB | 52 MiB | 152 MiB | 2026-12-21, 20 panes, kit fili-ui 0.42.1; nothing runs when the window is closed |
| 0.2.0 | 0 % | ~2 % | 84 MiB | 50 MiB | 149 MiB | 2026-12-22, 20 panes + the panes applications declare, kit fili-ui 0.42.1 |

## Build

    make dev run      quick build, then the window with the QML read from the sources
    make dev demo     the same window with every command replaced by the fake programs of tests/bin: nothing changes
    make check        formatting, unit tests, the commands against the fake programs, translations, menu, ctl catalog
    sudo make install

Qt 6 (qt6-declarative, qt6-svg, qt6-wayland), Rust, and the `Fili.UI` kit pinned in `Cargo.toml`.

## License

GPL-3.0-or-later. Fonts: Jost and JetBrains Mono (SIL OFL 1.1), FiliIcons (Lucide, ISC); see `licenses/`.
