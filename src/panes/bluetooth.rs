//! Bluetooth: `fili-bt list --json` (the controller and the devices), `power on|off`, `connect|disconnect|forget|pair
//! ADDRESS`, `scan SECONDS` (the devices around, to pair one).

use super::Pane;
use crate::commands::{json_of, line};
use serde_json::{Value, json};

pub const PANE: Pane =
    Pane { id: "bluetooth", needs: &["fili-bt"], settings: &["set-bluetooth", "set-bluetooth-device"], command, read };

/// AA:BB:CC:DD:EE:FF
fn address(v: &str) -> bool {
    v.len() == 17 && v.split(':').count() == 6 && v.split(':').all(|b| b.len() == 2 && b.chars().all(|c| c.is_ascii_hexdigit()))
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-bluetooth", [s @ ("on" | "off")]) => Some(line(&["fili-bt", "power", s])),
        ("set-bluetooth", ["scan"]) => Some(line(&["fili-bt", "scan", "8"])),
        ("set-bluetooth-device", [verb @ ("connect" | "disconnect" | "forget" | "pair"), a]) if address(a) => {
            Some(line(&["fili-bt", verb, a]))
        }
        _ => None,
    }
}

fn read() -> Value {
    let list = json_of(&["fili-bt", "list", "--json"]);
    if list.is_null() { json!({ "available": false, "failed": true, "powered": false, "devices": [] }) } else { list }
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-bluetooth", "off").unwrap(), ["fili-bt", "power", "off"]);
        assert_eq!(command("set-bluetooth", "scan").unwrap(), ["fili-bt", "scan", "8"]);
        assert_eq!(
            command("set-bluetooth-device", "forget AA:00:00:00:00:0b").unwrap(),
            ["fili-bt", "forget", "AA:00:00:00:00:0b"]
        );
        for (s, v) in [
            ("set-bluetooth", "maybe"),
            ("set-bluetooth-device", "connect AA:00"),
            ("set-bluetooth-device", "trust AA:00:00:00:00:01"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
