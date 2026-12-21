//! Keyboard: `fili-keyboard get --json` (layouts "fr,us", variants "bepo,"), `layouts`, `variants LAYOUT` (for each layout
//! of the list), `set LAYOUTS [VARIANTS]` (niri validates it, then reloads).

use super::Pane;
use crate::commands::{json_of, line};
use serde_json::{Map, Value, json};

pub const PANE: Pane =
    Pane { id: "keyboard", needs: &["fili-keyboard"], settings: &["set-keyboard", "set-keyboard-backlight"], command, read };

/// A list of xkb names: "fr,us", "bepo_afnor," (an empty item is the default variant)
fn names(v: &str) -> bool {
    !v.is_empty()
        && v.len() <= 128
        && v.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || matches!(c, '_' | ',' | '-'))
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-keyboard", [l]) if names(l) && !l.starts_with(',') => Some(line(&["fili-keyboard", "set", l])),
        ("set-keyboard", [l, v]) if names(l) && !l.starts_with(',') && names(v) => Some(line(&["fili-keyboard", "set", l, v])),
        ("set-keyboard-backlight", [p]) if p.len() <= 3 && p.parse::<u8>().is_ok_and(|p| p <= 100) => {
            Some(line(&["brightnessctl", "-q", "-d", "*kbd_backlight", "set", &format!("{p}%")]))
        }
        _ => None,
    }
}

fn read() -> Value {
    let current = json_of(&["fili-keyboard", "get", "--json"]);
    let mut variants = Map::new();
    if let Some(layouts) = current.get("layout").and_then(Value::as_str) {
        for l in layouts.split(',').filter(|l| !l.is_empty()) {
            variants.insert(l.to_string(), json_of(&["fili-keyboard", "variants", l]));
        }
    }
    json!({
        "current": current,
        "layouts": json_of(&["fili-keyboard", "layouts"]),
        "variants": variants,
        // The light of the keys, null without one
        "backlight": super::displays::brightness(&["brightnessctl", "-m", "-d", "*kbd_backlight"]),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-keyboard", "fr,us bepo_afnor,").unwrap(), ["fili-keyboard", "set", "fr,us", "bepo_afnor,"]);
        assert_eq!(command("set-keyboard", "us").unwrap(), ["fili-keyboard", "set", "us"]);
        assert_eq!(command("set-keyboard-backlight", "0").unwrap(), ["brightnessctl", "-q", "-d", "*kbd_backlight", "set", "0%"]);
        assert!(command("set-keyboard-backlight", "250").is_err());
        for v in ["", "Fr", "fr;us", ",us", "fr us x"] {
            assert!(command("set-keyboard", v).is_err(), "{v:?}");
        }
    }
}
