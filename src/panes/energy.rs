//! Energy: `fili-power-profile status|set`, `bar-toggle idle get|set` (the delays on the adapter and on battery).

use super::Pane;
use crate::commands::{json_of, line, output, seconds};
use serde_json::{Value, json};

pub const PANE: Pane = Pane { id: "energy", needs: &[], settings: &["set-power-mode", "set-idle"], command, read };

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-power-mode", [m @ ("power-saver" | "balanced" | "performance")]) => Some(line(&["fili-power-profile", "set", m])),
        ("set-idle", [source @ ("ac" | "battery"), lock, off, sleep]) if [lock, off, sleep].iter().all(|s| seconds(s)) => {
            Some(line(&["bar-toggle", "idle", "set", source, lock, off, sleep]))
        }
        _ => None,
    }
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

fn read() -> Value {
    json!({
        "profile": json_of(&["fili-power-profile", "status"]),
        "battery": has_battery(),
        "ac": idle("ac"),
        "on_battery": idle("battery"),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-power-mode", "balanced").unwrap(), ["fili-power-profile", "set", "balanced"]);
        assert_eq!(
            command("set-idle", "battery 120 300 0").unwrap(),
            ["bar-toggle", "idle", "set", "battery", "120", "300", "0"]
        );
        for (s, v) in [("set-power-mode", "turbo"), ("set-idle", "ac 1 2"), ("set-idle", "ac -1 2 3")] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
