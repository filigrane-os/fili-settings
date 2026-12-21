//! The panes of the window, one module each: the settings it changes, the command each change runs, what it reads.
//! Adding a pane: a module here, its line in `ALL` (the order of the grid), its QML file `qml/<Name>Pane.qml` and its entry
//! in the `paneList` of `qml/Main.qml`.

use serde_json::Value;

mod appearance;
mod energy;
mod language;
mod sync;
mod updates;

pub struct Pane {
    /// The id of `--pane`, `show-pane` and `get`, the page id of the Settings window of the shell
    pub id: &'static str,
    /// The changes it offers (`set-theme`...)
    pub settings: &'static [&'static str],
    /// The command of a change (setting, value), None when the value is not one the pane could choose
    pub command: fn(&str, &str) -> Option<Vec<String>>,
    /// What it shows
    pub read: fn() -> Value,
}

/// Every pane, in the order of the grid
pub const ALL: &[Pane] = &[appearance::PANE, language::PANE, energy::PANE, updates::PANE, sync::PANE];
