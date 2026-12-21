//! Firewall: Douane, `fili-firewall-engine status --json` (in the kernel or not, the mode, the rules), `on|off`, `mode
//! light|medium|strict`. The rules and the questions stay in Douane (fili-firewall), opened from the pane.

use super::Pane;
use crate::commands::{find, json_of, line};
use serde_json::{Value, json};

pub const PANE: Pane = Pane { id: "firewall", needs: &[], settings: &["set-firewall", "set-firewall-mode"], command, read };

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.trim()) {
        ("set-firewall", s @ ("on" | "off")) => Some(line(&["fili-firewall-engine", s])),
        // Douane is a window: started apart, the change is done once it is open
        ("set-firewall", "open") => find("fili-firewall").map(|p| line(&["setsid", "-f", &p.to_string_lossy()])),
        ("set-firewall-mode", m @ ("light" | "medium" | "strict")) => Some(line(&["fili-firewall-engine", "mode", m])),
        _ => None,
    }
}

fn read() -> Value {
    let installed = find("fili-firewall-engine").is_some();
    json!({ "installed": installed, "app": find("fili-firewall").is_some(),
            "status": if installed { json_of(&["fili-firewall-engine", "status", "--json"]) } else { Value::Null } })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-firewall", "off").unwrap(), ["fili-firewall-engine", "off"]);
        assert_eq!(command("set-firewall-mode", "strict").unwrap(), ["fili-firewall-engine", "mode", "strict"]);
        for (s, v) in [("set-firewall", "unload"), ("set-firewall-mode", "paranoid")] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
