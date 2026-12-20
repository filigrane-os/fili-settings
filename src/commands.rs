//! The commands behind the panes. Réglages keeps no setting of its own: each pane reads what the command that owns a
//! setting prints (`read`), and each change runs that command (`command`). Nothing else writes a file.
//!
//! A change is named by a setting and a value (`set-theme filigrane`), checked here before anything runs: the window, the
//! bar menu and `fili-settings ctl` all go through `command`, so a value that the window could not choose cannot be run.

use serde_json::{Value, json};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

/// The panes, in the order of the grid. `power` is the name of the same pane in the Settings window of the shell.
pub const PANES: &[&str] = &["appearance", "language", "energy", "updates", "sync"];

pub fn pane_id(name: &str) -> Option<&'static str> {
    let name = if name == "power" { "energy" } else { name };
    PANES.iter().copied().find(|p| *p == name)
}

/// The settings a change can name, with the pane that shows them
pub const SETTINGS: &[(&str, &str)] = &[
    ("set-theme", "appearance"),
    ("set-mode", "appearance"),
    ("set-accent", "appearance"),
    ("set-window-part", "appearance"),
    ("set-language", "language"),
    ("set-power-mode", "energy"),
    ("set-idle", "energy"),
    ("set-update-channel", "updates"),
    ("set-auto-update", "updates"),
    ("set-auto-update-option", "updates"),
];

pub fn pane_of(setting: &str) -> Option<&'static str> {
    SETTINGS.iter().find(|(s, _)| *s == setting).map(|(_, p)| *p)
}

/// A word made of the characters a theme, accent, language or channel name can have
fn word(v: &str) -> bool {
    !v.is_empty() && v.len() <= 64 && v.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '_' | '.' | '@'))
}

fn seconds(v: &str) -> bool {
    !v.is_empty() && v.len() <= 7 && v.chars().all(|c| c.is_ascii_digit())
}

/// The command a change runs: program and arguments, never through a shell. An error says what is wrong with the value.
pub fn command(setting: &str, value: &str) -> Result<Vec<String>, String> {
    let v: Vec<&str> = value.split_whitespace().collect();
    let line = |words: &[&str]| words.iter().map(|w| w.to_string()).collect::<Vec<_>>();
    let bad = || Err(format!("{setting}: invalid value {value:?}"));
    match (setting, v.as_slice()) {
        ("set-theme", [id]) if word(id) => Ok(line(&["fili-theme", "use", id])),
        ("set-mode", [m @ ("dark" | "light")]) => Ok(line(&["fili-theme", m])),
        ("set-accent", [name]) if word(name) => Ok(line(&["fili-theme", "accent", name])),
        ("set-window-part", [part @ ("header" | "footer" | "attention"), state @ ("on" | "off" | "default")]) => {
            Ok(line(&["fili-theme", part, state]))
        }
        ("set-language", [code]) if word(code) => Ok(line(&["fili-lang", "set", code])),
        ("set-power-mode", [m @ ("power-saver" | "balanced" | "performance")]) => Ok(line(&["fili-power-profile", "set", m])),
        ("set-idle", [source @ ("ac" | "battery"), lock, off, sleep]) if [lock, off, sleep].iter().all(|s| seconds(s)) => {
            Ok(line(&["bar-toggle", "idle", "set", source, lock, off, sleep]))
        }
        ("set-update-channel", [c @ ("stable" | "test" | "dev")]) => Ok(line(&["fili-update", "channel", "set", c])),
        ("set-auto-update", [s @ ("on" | "off")]) => Ok(line(&["fili-update", "auto", s])),
        ("set-auto-update-option", [key @ "frequency", f @ ("daily" | "weekly")]) => {
            Ok(line(&["fili-update", "auto", "set", key, f]))
        }
        ("set-auto-update-option", [key @ ("idle" | "on_battery" | "notify"), b @ ("true" | "false")]) => {
            Ok(line(&["fili-update", "auto", "set", key, b]))
        }
        _ if pane_of(setting).is_none() => Err(format!("unknown setting: {setting}")),
        _ => bad(),
    }
}

/// A program of the session: on PATH, else in ~/.local/bin (the scripts of the distribution, when the window was started
/// by something that has no ~/.local/bin on its PATH)
pub fn find(program: &str) -> Option<PathBuf> {
    let home = std::env::var_os("HOME").map(|h| Path::new(&h).join(".local/bin"));
    std::env::var_os("PATH")
        .map(|p| std::env::split_paths(&p).collect::<Vec<_>>())
        .unwrap_or_default()
        .into_iter()
        .chain(home)
        .map(|d| d.join(program))
        .find(|p| p.is_file())
}

/// What a command printed, trimmed, when it succeeded
fn output(words: &[&str]) -> Option<String> {
    let program = find(words[0])?;
    let out = Command::new(program).args(&words[1..]).stdin(Stdio::null()).stderr(Stdio::null()).output().ok()?;
    out.status.success().then(|| String::from_utf8_lossy(&out.stdout).trim().to_string())
}

fn json_of(words: &[&str]) -> Value {
    output(words).and_then(|t| serde_json::from_str(&t).ok()).unwrap_or(Value::Null)
}

fn text_of(words: &[&str]) -> Value {
    output(words).filter(|t| !t.is_empty()).map(Value::from).unwrap_or(Value::Null)
}

/// `bar-toggle idle get ac` prints "LOCK SCREEN_OFF SLEEP" in seconds
fn idle(source: &str) -> Value {
    let Some(text) = output(&["bar-toggle", "idle", "get", source]) else { return Value::Null };
    let n: Vec<u64> = text.split_whitespace().filter_map(|w| w.parse().ok()).collect();
    match n.as_slice() {
        [lock, off, sleep] => json!({ "lock": lock, "screen_off": off, "sleep": sleep }),
        _ => Value::Null,
    }
}

fn has_battery() -> bool {
    let dir = std::env::var("FILI_SETTINGS_POWER_SUPPLY").unwrap_or_else(|_| "/sys/class/power_supply".into());
    std::fs::read_dir(dir).is_ok_and(|d| d.flatten().any(|e| e.file_name().to_string_lossy().starts_with("BAT")))
}

/// What a pane shows, as JSON. A value the command could not give is null: the pane says it is unavailable.
pub fn read(pane: &str) -> Value {
    match pane {
        "appearance" => json!({
            "themes": json_of(&["fili-theme", "list", "--json"]),
            "mode": text_of(&["fili-theme", "get"]),
            "accent": text_of(&["fili-theme", "accent"]),
            "accents": output(&["fili-theme-resolve", "accents"])
                .map(|t| Value::from(t.lines().map(str::trim).filter(|l| !l.is_empty()).collect::<Vec<_>>()))
                .unwrap_or(Value::Null),
            "header": text_of(&["fili-theme", "header"]),
            "footer": text_of(&["fili-theme", "footer"]),
            "attention": text_of(&["fili-theme", "attention"]),
        }),
        "language" => json!({ "languages": json_of(&["fili-lang", "list"]) }),
        "energy" => json!({
            "profile": json_of(&["fili-power-profile", "status"]),
            "battery": has_battery(),
            "ac": idle("ac"),
            "on_battery": idle("battery"),
        }),
        "updates" => json!({
            "installed": find("fili-update").is_some(),
            "channel": json_of(&["fili-update", "channel", "get", "--json"]),
            "auto": json_of(&["fili-update", "auto", "status", "--json"]),
        }),
        _ => json!({}),
    }
}

/// Runs a change and waits for it (a password window may be open meanwhile). Err: the reason it did not happen, the last
/// line the command wrote on its error output.
pub fn run(words: &[String]) -> Result<(), String> {
    let program = find(&words[0]).ok_or_else(|| format!("{} is not installed", words[0]))?;
    log::info!("run: {}", words.join(" "));
    let out = Command::new(program).args(&words[1..]).stdin(Stdio::null()).output().map_err(|e| format!("{}: {e}", words[0]))?;
    if out.status.success() {
        return Ok(());
    }
    let err = String::from_utf8_lossy(&out.stderr);
    let line = err.lines().rev().find(|l| !l.trim().is_empty()).unwrap_or("").trim().to_string();
    let why = line.split_once(": ").map_or(line.clone(), |(_, why)| why.to_string());
    Err(if why.is_empty() { format!("{} failed", words.join(" ")) } else { why })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_change_becomes_the_command_that_owns_the_setting() {
        assert_eq!(command("set-theme", "contraste").unwrap(), ["fili-theme", "use", "contraste"]);
        assert_eq!(command("set-mode", "light").unwrap(), ["fili-theme", "light"]);
        assert_eq!(command("set-window-part", "header off").unwrap(), ["fili-theme", "header", "off"]);
        assert_eq!(command("set-language", "fr").unwrap(), ["fili-lang", "set", "fr"]);
        assert_eq!(command("set-power-mode", "balanced").unwrap(), ["fili-power-profile", "set", "balanced"]);
        assert_eq!(
            command("set-idle", "battery 120 300 0").unwrap(),
            ["bar-toggle", "idle", "set", "battery", "120", "300", "0"]
        );
        assert_eq!(command("set-update-channel", "test").unwrap(), ["fili-update", "channel", "set", "test"]);
        assert_eq!(command("set-auto-update", "off").unwrap(), ["fili-update", "auto", "off"]);
        assert_eq!(
            command("set-auto-update-option", "frequency weekly").unwrap(),
            ["fili-update", "auto", "set", "frequency", "weekly"]
        );
    }

    #[test]
    fn a_value_the_window_could_not_choose_runs_nothing() {
        for (setting, value) in [
            ("set-theme", "a;rm -rf ~"),
            ("set-theme", ""),
            ("set-mode", "blue"),
            ("set-window-part", "sidebar on"),
            ("set-power-mode", "turbo"),
            ("set-idle", "ac 1 2"),
            ("set-idle", "ac -1 2 3"),
            ("set-update-channel", "main"),
            ("set-auto-update-option", "frequency hourly"),
            ("set-auto-update-option", "enabled true"),
            ("set-language", "fr en"),
        ] {
            assert!(command(setting, value).is_err(), "{setting} {value:?}");
        }
        assert_eq!(command("set-volume", "3").unwrap_err(), "unknown setting: set-volume");
    }

    #[test]
    fn every_setting_belongs_to_a_pane() {
        for (setting, pane) in SETTINGS {
            assert!(PANES.contains(pane), "{setting}");
        }
        assert_eq!(pane_id("power"), Some("energy"));
        assert_eq!(pane_id("display"), None);
    }
}
