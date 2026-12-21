//! The panes of the window, one module each: the settings it changes, the command each change runs, what it reads.
//! Adding a pane: a module here, its line in `ALL` (the order of the grid), its QML file `qml/<Name>Pane.qml` and its entry
//! in the `paneList` of `qml/Main.qml`.

use serde_json::Value;

mod about;
mod appearance;
mod assistant;
mod bluetooth;
mod defaults;
mod displays;
mod energy;
mod firewall;
mod keyboard;
mod language;
mod lock;
mod login;
mod network;
mod notifications;
mod region;
mod sound;
mod sync;
mod updates;
mod wallpaper;
mod workspaces;

pub struct Pane {
    /// The id of `--pane`, `show-pane` and `get`, the page id of the Settings window of the shell
    pub id: &'static str,
    /// The commands without which it has nothing to show: when one is not installed, the window says so in place of the
    /// pane (the others it reads only leave a note)
    pub needs: &'static [&'static str],
    /// The changes it offers (`set-theme`...)
    pub settings: &'static [&'static str],
    /// The command of a change (setting, value), None when the value is not one the pane could choose
    pub command: fn(&str, &str) -> Option<Vec<String>>,
    /// What it shows
    pub read: fn() -> Value,
}

/// Every pane, in the order of the grid
pub const ALL: &[Pane] = &[
    // Personal
    appearance::PANE,
    language::PANE,
    region::PANE,
    wallpaper::PANE,
    notifications::PANE,
    defaults::PANE,
    assistant::PANE,
    // Hardware
    energy::PANE,
    sound::PANE,
    bluetooth::PANE,
    keyboard::PANE,
    displays::PANE,
    // Network
    network::PANE,
    firewall::PANE,
    // System
    updates::PANE,
    lock::PANE,
    login::PANE,
    workspaces::PANE,
    sync::PANE,
    about::PANE,
];
