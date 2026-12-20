# Réglages (fili-settings)

The settings of [Filigrane](https://github.com/filigrane-os/filigrane) in one window, like the System Preferences of
Mac OS X: a grid of panes by category, Back / Forward, Show All (Ctrl+L) and a search field (Ctrl+F).

Réglages keeps no setting of its own. Each pane reads a setting from the command that owns it and changes it through
that same command, so the bar, a terminal, Lia and this window always agree:

| Pane | Reads | Changes |
|---|---|---|
| Appearance | `fili-theme list --json`, `get`, `accent`, `header`, `footer`, `attention` | `fili-theme use`, `dark`/`light`, `accent`, `header`/`footer`/`attention on\|off` |
| Language | `fili-lang list` | `fili-lang set CODE\|system` |
| Energy | `fili-power-profile status`, `bar-toggle idle get ac\|battery` | `fili-power-profile set`, `bar-toggle idle set` |
| Updates | `fili-update channel get --json`, `auto status --json` | `fili-update channel set`, `auto on\|off\|set` |
| Storage & Sync | (placeholder) | |

A command that is missing greys its pane out. The update channel and turning automatic updates on ask for the
administrator password (the system asks it).

The same from a terminal:

    fili-settings get PANE                what a pane shows, as JSON
    fili-settings set SETTING VALUE...    set-theme ID, set-mode dark|light, set-language fr, set-power-mode balanced…
    fili-settings ctl [--pid PID] action NAME [ARG] | state | actions

`fili-settings --pane energy` opens the window on a pane (or shows it in the window already open).

## Build

    make dev run      quick build, then the window with the QML read from the sources
    make dev demo     the same window with every command replaced by the fake programs of tests/bin: nothing changes
    make check        formatting, unit tests, the commands against the fake programs, translations, menu, ctl catalog
    sudo make install

Qt 6 (qt6-declarative, qt6-svg, qt6-wayland), Rust, and the `Fili.UI` kit pinned in `Cargo.toml`.

## License

GPL-3.0-or-later. Fonts: Jost and JetBrains Mono (SIL OFL 1.1), FiliIcons (Lucide, ISC); see `licenses/`.
