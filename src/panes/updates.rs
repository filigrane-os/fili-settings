//! Updates: `fili-update channel get --json|set`, `fili-update auto status --json|on|off|set KEY VALUE` (Arrivage).

use super::Pane;
use crate::commands::{find, json_of, line};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "updates",
    needs: &[],
    settings: &["set-update-channel", "set-auto-update", "set-auto-update-option"],
    command,
    read,
};

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-update-channel", [c @ ("stable" | "test" | "dev")]) => Some(line(&["fili-update", "channel", "set", c])),
        ("set-auto-update", [s @ ("on" | "off")]) => Some(line(&["fili-update", "auto", s])),
        ("set-auto-update-option", [key @ "frequency", f @ ("daily" | "weekly")]) => {
            Some(line(&["fili-update", "auto", "set", key, f]))
        }
        ("set-auto-update-option", [key @ ("idle" | "on_battery" | "notify"), b @ ("true" | "false")]) => {
            Some(line(&["fili-update", "auto", "set", key, b]))
        }
        _ => None,
    }
}

fn read() -> Value {
    json!({
        "installed": find("fili-update").is_some(),
        "channel": json_of(&["fili-update", "channel", "get", "--json"]),
        "auto": json_of(&["fili-update", "auto", "status", "--json"]),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-update-channel", "test").unwrap(), ["fili-update", "channel", "set", "test"]);
        assert_eq!(command("set-auto-update", "off").unwrap(), ["fili-update", "auto", "off"]);
        assert_eq!(
            command("set-auto-update-option", "frequency weekly").unwrap(),
            ["fili-update", "auto", "set", "frequency", "weekly"]
        );
        for (s, v) in [
            ("set-update-channel", "main"),
            ("set-auto-update-option", "frequency hourly"),
            ("set-auto-update-option", "enabled true"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
