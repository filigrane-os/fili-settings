//! Login items: `fili-login list --json`, `add NAME COMMAND`, `edit ID NAME COMMAND`, `remove ID`, `enable|disable ID`.

use super::Pane;
use crate::commands::{fields, json_of, line, on_off, text_arg};
use serde_json::Value;

pub const PANE: Pane = Pane {
    id: "login",
    needs: &["fili-login"],
    settings: &["set-login-add", "set-login-edit", "set-login-remove", "set-login-item"],
    command,
    read,
};

fn id(v: &str) -> bool {
    !v.is_empty()
        && v.len() <= 64
        && v.starts_with(|c: char| c.is_ascii_lowercase())
        && v.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '-')
}

/// A name or a command of login.toml: one line, no double quote nor backslash (fili-login refuses them too)
fn text(v: &str) -> bool {
    text_arg(v) && !v.contains(['"', '\\'])
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, fields(value).as_slice()) {
        // NAME<TAB>COMMAND, ID<TAB>NAME<TAB>COMMAND
        ("set-login-add", [name, cmd]) if text(name) && text(cmd) => Some(line(&["fili-login", "add", name, cmd])),
        ("set-login-edit", [i, name, cmd]) if id(i) && text(name) && text(cmd) => {
            Some(line(&["fili-login", "edit", i, name, cmd]))
        }
        ("set-login-remove", [i]) if id(i) => Some(line(&["fili-login", "remove", i])),
        ("set-login-item", [v]) => {
            let (i, state) = v.split_once(' ')?;
            (id(i) && on_off(state)).then(|| line(&["fili-login", if state == "on" { "enable" } else { "disable" }, i]))
        }
        _ => None,
    }
}

fn read() -> Value {
    json_of(&["fili-login", "list", "--json"])
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(
            command("set-login-add", "Proton Bridge\tprotonmail-bridge --noninteractive").unwrap()[2..],
            ["Proton Bridge", "protonmail-bridge --noninteractive"]
        );
        assert_eq!(command("set-login-item", "proton-bridge off").unwrap(), ["fili-login", "disable", "proton-bridge"]);
        for (s, v) in [
            ("set-login-add", "x"),
            ("set-login-add", "x\techo \"hi\""),
            ("set-login-remove", "../x"),
            ("set-login-item", "a maybe"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
