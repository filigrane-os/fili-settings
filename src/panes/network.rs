//! Network: Wi-Fi through `fili-net` (iwd): `list`, `scan`, `connect SSID`, `disconnect`, `forget SSID`, `power on|off`.
//! A secured network never joined needs its password: `join` opens the network panel of the bar, which asks for it.

use super::Pane;
use crate::commands::{json_of, line, text_arg};
use serde_json::{Value, json};

pub const PANE: Pane = Pane { id: "network", needs: &["fili-net"], settings: &["set-wifi"], command, read };

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    if setting != "set-wifi" {
        return None;
    }
    let (verb, ssid) = value.split_once(' ').map_or((value, ""), |(v, s)| (v, s.trim()));
    match verb {
        "on" | "off" if ssid.is_empty() => Some(line(&["fili-net", "power", verb])),
        "scan" | "disconnect" if ssid.is_empty() => Some(line(&["fili-net", verb])),
        "join" if ssid.is_empty() => Some(line(&["fili-shell", "panel", "network"])),
        "connect" | "forget" if text_arg(ssid) && ssid.len() <= 32 => Some(line(&["fili-net", verb, ssid])),
        _ => None,
    }
}

fn read() -> Value {
    let list = json_of(&["fili-net", "list"]);
    if list.is_null() { json!({ "device": "", "failed": true, "powered": false, "networks": [] }) } else { list }
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-wifi", "connect Café de la gare").unwrap(), ["fili-net", "connect", "Café de la gare"]);
        assert_eq!(command("set-wifi", "off").unwrap(), ["fili-net", "power", "off"]);
        assert_eq!(command("set-wifi", "join").unwrap(), ["fili-shell", "panel", "network"]);
        for v in ["connect", "connect -x", "forget a\nb", "off now", "reboot"] {
            assert!(command("set-wifi", v).is_err(), "{v:?}");
        }
    }
}
