//! Notifications: `fili-shell notification settings` (JSON) and `fili-shell notification set KEY VALUE [APP]`. The
//! shell keeps them (do not disturb, the fullscreen rule, the sounds, each application).

use super::Pane;
use crate::commands::{fields, json_of, line, on_off, text_arg};
use serde_json::Value;

pub const PANE: Pane = Pane {
    id: "notifications",
    needs: &["fili-shell"],
    settings: &[
        "set-dnd",
        "set-notify-fullscreen",
        "set-notify-sound",
        "set-plug-sound",
        "set-default-sound",
        "set-app-notify",
        "set-app-sound",
    ],
    command,
    read,
};

/// The name of a sound of the shell: letters, digits, spaces and `. _ -`, not starting with a dot or a dash
fn sound(v: &str) -> bool {
    !v.is_empty()
        && v.len() <= 80
        && !v.starts_with(['.', '-'])
        && v.chars().all(|c| c.is_ascii_alphanumeric() || " ._-".contains(c))
}

fn set(key: &str, value: &str, app: Option<&str>) -> Vec<String> {
    let mut w = line(&["fili-shell", "notification", "set", key, value]);
    w.extend(app.map(str::to_string));
    w
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    let f = vec![value.trim()];
    let (first, rest) = value.split_once(' ').map_or((value, ""), |(a, b)| (a, b.trim()));
    match (setting, f.as_slice()) {
        ("set-dnd", [v]) if on_off(v) => Some(set("dnd", v, None)),
        ("set-notify-fullscreen", [v]) if on_off(v) => Some(set("fullscreen", v, None)),
        ("set-notify-sound", [v]) if on_off(v) => Some(set("sound", v, None)),
        ("set-plug-sound", [v]) if on_off(v) => Some(set("plug", v, None)),
        ("set-default-sound", [v]) if sound(v) && *v != "none" => Some(set("default-sound", v, None)),
        // "on|off APP": the rest of the line is the name of the application (it may have spaces)
        ("set-app-notify", _) if on_off(first) && !rest.is_empty() && text_arg(rest) => {
            Some(set("app-enabled", first, Some(rest)))
        }
        // "SOUND<TAB>APP" (a sound may have spaces too): default, none or a sound of the list
        ("set-app-sound", _) => match fields(value).as_slice() {
            [v, app] if sound(v) && text_arg(app) => Some(set("app-sound", v, Some(app))),
            _ => None,
        },
        _ => None,
    }
}

fn read() -> Value {
    json_of(&["fili-shell", "notification", "settings"])
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-dnd", "on").unwrap(), ["fili-shell", "notification", "set", "dnd", "on"]);
        assert_eq!(command("set-app-notify", "off Google Chrome").unwrap()[4..], ["off", "Google Chrome"]);
        assert_eq!(command("set-app-sound", "default\tfili-mail").unwrap()[3..], ["app-sound", "default", "fili-mail"]);
        for (s, v) in
            [("set-dnd", "maybe"), ("set-app-notify", "off"), ("set-app-sound", "x;y\tapp"), ("set-default-sound", "none")]
        {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
