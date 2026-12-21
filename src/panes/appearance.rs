//! Appearance: `fili-theme` (theme, light or dark, accent, parts of the windows).

use super::Pane;
use crate::commands::{json_of, line, lines_of, text_of, word};
use serde_json::{Value, json};

pub const PANE: Pane =
    Pane { id: "appearance", settings: &["set-theme", "set-mode", "set-accent", "set-window-part"], command, read };

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    let v: Vec<&str> = value.split_whitespace().collect();
    match (setting, v.as_slice()) {
        ("set-theme", [id]) if word(id) => Some(line(&["fili-theme", "use", id])),
        ("set-mode", [m @ ("dark" | "light")]) => Some(line(&["fili-theme", m])),
        ("set-accent", [name]) if word(name) => Some(line(&["fili-theme", "accent", name])),
        ("set-window-part", [part @ ("header" | "footer" | "attention"), state @ ("on" | "off" | "default")]) => {
            Some(line(&["fili-theme", part, state]))
        }
        _ => None,
    }
}

fn read() -> Value {
    json!({
        "themes": json_of(&["fili-theme", "list", "--json"]),
        "mode": text_of(&["fili-theme", "get"]),
        "accent": text_of(&["fili-theme", "accent"]),
        "accents": lines_of(&["fili-theme-resolve", "accents"]),
        // The tones of each accent (dark, dark bright, light, light bright) for the round swatches
        "tones": json_of(&["fili-theme-resolve", "json"]).get("accents").cloned().unwrap_or(Value::Null),
        "header": text_of(&["fili-theme", "header"]),
        "footer": text_of(&["fili-theme", "footer"]),
        "attention": text_of(&["fili-theme", "attention"]),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-theme", "contraste").unwrap(), ["fili-theme", "use", "contraste"]);
        assert_eq!(command("set-mode", "light").unwrap(), ["fili-theme", "light"]);
        assert_eq!(command("set-window-part", "header off").unwrap(), ["fili-theme", "header", "off"]);
        for (s, v) in [("set-theme", "a;rm -rf ~"), ("set-theme", ""), ("set-mode", "blue"), ("set-window-part", "sidebar on")] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
