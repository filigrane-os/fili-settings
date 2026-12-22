//! Lock Screen: `fili-lock-auth status` (JSON), `enable|disable sign|fingerprint`, `sign clear`. Drawing a sign and
//! adding a finger need the dot grid of fili-lock and the reader: `set-lock-setup yes` opens the window of the shell that
//! does them (`fili-shell lock-setup`).

use super::Pane;
use crate::commands::{find, json_of, line};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "lock",
    needs: &["fili-lock-auth"],
    settings: &["set-unlock-sign", "set-unlock-fingerprint", "set-sign-clear", "set-lock-setup"],
    command,
    read,
};

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    let state = |v: &str| match v {
        "on" => Some("enable"),
        "off" => Some("disable"),
        _ => None,
    };
    match setting {
        "set-unlock-sign" => state(value).map(|s| line(&["fili-lock-auth", s, "sign"])),
        "set-unlock-fingerprint" => state(value).map(|s| line(&["fili-lock-auth", s, "fingerprint"])),
        "set-sign-clear" if value == "yes" => Some(line(&["fili-lock-auth", "sign", "clear"])),
        "set-lock-setup" if value == "yes" => Some(line(&["fili-shell", "lock-setup"])),
        _ => None,
    }
}

fn read() -> Value {
    json!({ "status": json_of(&["fili-lock-auth", "status"]), "fprintd": find("fprintd-list").is_some() })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-unlock-sign", "off").unwrap(), ["fili-lock-auth", "disable", "sign"]);
        assert_eq!(command("set-sign-clear", "yes").unwrap(), ["fili-lock-auth", "sign", "clear"]);
        assert!(command("set-sign-clear", "").is_err());
        assert!(command("set-unlock-fingerprint", "1").is_err());
        assert_eq!(command("set-lock-setup", "yes").unwrap(), ["fili-shell", "lock-setup"]);
    }
}
