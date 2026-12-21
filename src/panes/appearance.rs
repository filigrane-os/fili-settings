//! Appearance: `fili-theme` (theme, light or dark, accent, parts of the windows, interface font, application icons, and
//! `reset`, which removes the user's own colour and type tweaks from theme.toml; the window asks first).

use super::Pane;
use crate::commands::{json_of, line, lines_of, text_of, word};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "appearance",
    needs: &["fili-theme"],
    settings: &["set-theme", "set-mode", "set-accent", "set-window-part", "set-font", "set-app-icons", "set-theme-reset"],
    command,
    read,
};

/// A font family as `fili-theme font` takes it: letters, digits, spaces and `. _ -`
fn family(v: &str) -> bool {
    !v.trim().is_empty()
        && v.len() <= 64
        && !v.starts_with('-')
        && v.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, ' ' | '.' | '_' | '-'))
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    // The family is one argument, spaces included ("DejaVu Sans")
    if setting == "set-font" {
        return family(value).then(|| line(&["fili-theme", "font", value.trim()]));
    }
    let v: Vec<&str> = value.split_whitespace().collect();
    match (setting, v.as_slice()) {
        ("set-theme", [id]) if word(id) => Some(line(&["fili-theme", "use", id])),
        ("set-mode", [m @ ("dark" | "light")]) => Some(line(&["fili-theme", m])),
        ("set-accent", [name]) if word(name) => Some(line(&["fili-theme", "accent", name])),
        ("set-window-part", [part @ ("header" | "footer" | "attention"), state @ ("on" | "off" | "default")]) => {
            Some(line(&["fili-theme", part, state]))
        }
        ("set-app-icons", [which @ ("theme" | "original")]) => Some(line(&["fili-theme", "icons", which])),
        ("set-theme-reset", ["tweaks"]) => Some(line(&["fili-theme", "reset"])),
        _ => None,
    }
}

fn read() -> Value {
    let resolved = json_of(&["fili-theme-resolve", "json"]);
    json!({
        "themes": json_of(&["fili-theme", "list", "--json"]),
        "mode": text_of(&["fili-theme", "get"]),
        "accent": text_of(&["fili-theme", "accent"]),
        "accents": lines_of(&["fili-theme-resolve", "accents"]),
        // The tones of each accent (dark, dark bright, light, light bright) for the round swatches
        "tones": resolved.get("accents").cloned().unwrap_or(Value::Null),
        // The interface font in use ("Jost" by default) and the families offered (Latin text fonts of fontconfig)
        "font": resolved["dark"]["font"],
        "fonts": lines_of(&["fili-theme", "fonts"]),
        // theme: the icons of the applications in the colours of the theme; original: their own
        "icons": text_of(&["fili-theme", "icons"]),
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
        assert_eq!(command("set-font", "DejaVu Sans").unwrap(), ["fili-theme", "font", "DejaVu Sans"]);
        assert_eq!(command("set-font", "default").unwrap(), ["fili-theme", "font", "default"]);
        assert_eq!(command("set-app-icons", "original").unwrap(), ["fili-theme", "icons", "original"]);
        assert_eq!(command("set-theme-reset", "tweaks").unwrap(), ["fili-theme", "reset"]);
        assert!(command("set-theme-reset", "").is_err());
        for (s, v) in [
            ("set-font", "Jost; rm -rf ~"),
            ("set-font", "--help"),
            ("set-font", " "),
            ("set-app-icons", "blue"),
            ("set-theme", "a;rm -rf ~"),
            ("set-theme", ""),
            ("set-mode", "blue"),
            ("set-window-part", "sidebar on"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
