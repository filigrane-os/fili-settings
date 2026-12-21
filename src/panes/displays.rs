//! Displays: `niri msg -j outputs` (the screens, their mode and scale) and `display-save status` (whether the layout of
//! these screens is kept). A change of scale goes through `niri msg output NAME scale X`, applied at once; `save` keeps the
//! layout (`display-save`, a kanshi profile). Resolution, rotation, position and turning a screen off can leave nothing
//! to see: they stay in the displays panel of the bar (`arrange`), which takes them back after 15 seconds unless confirmed.

use super::Pane;
use crate::commands::{json_of, line, text_of};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "displays",
    needs: &["niri"],
    settings: &["set-display-scale", "set-display", "set-brightness", "set-night-light"],
    command,
    read,
};

/// eDP-1, DP-3, HDMI-A-1
fn output(v: &str) -> bool {
    !v.is_empty() && v.len() <= 32 && v.chars().all(|c| c.is_ascii_alphanumeric() || c == '-')
}

fn scale(v: &str) -> bool {
    v.len() <= 5 && v.chars().all(|c| c.is_ascii_digit() || c == '.') && v.parse::<f64>().is_ok_and(|s| (0.5..=4.0).contains(&s))
}

/// 1 to 100: a screen at 0 % shows nothing, it is turned off with the screens of the bar instead
fn percent(v: &str) -> bool {
    v.len() <= 3 && v.parse::<u8>().is_ok_and(|p| (1..=100).contains(&p))
}

/// The percentage of `brightnessctl -m` ("intel_backlight,backlight,2845,16%,17777"); null without such a device
pub fn brightness(words: &[&str]) -> Value {
    crate::commands::output(words)
        .and_then(|t| {
            t.lines().next().and_then(|l| l.split(',').nth(3)).and_then(|p| p.trim_end_matches('%').parse::<u64>().ok())
        })
        .map(Value::from)
        .unwrap_or(Value::Null)
}

/// The night light: off, auto or on. Only through a bar-toggle that knows `night get`: an older one takes any other word
/// for a click and would turn the light off or on (FILIGRANE before December 2026); null then, the row says to update.
fn night() -> Value {
    let Some(script) = crate::commands::find("bar-toggle") else {
        return text_of(&["bar-toggle", "night", "get"]); // named as missing
    };
    if std::fs::read_to_string(script).is_ok_and(|t| t.contains("[ \"$2\" = get ]")) {
        text_of(&["bar-toggle", "night", "get"])
    } else {
        json!("old")
    }
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-display-scale", [o, s]) if output(o) && scale(s) => Some(line(&["niri", "msg", "output", o, "scale", s])),
        ("set-display", ["save"]) => Some(line(&["display-save"])),
        ("set-display", ["arrange"]) => Some(line(&["fili-shell", "panel", "display"])),
        ("set-brightness", [p]) if percent(p) => Some(line(&["brightnessctl", "-q", "-c", "backlight", "set", &format!("{p}%")])),
        ("set-night-light", [m @ ("off" | "auto" | "on")]) => Some(line(&["bar-toggle", "night", m])),
        _ => None,
    }
}

/// The screens sorted by name, with what the pane shows of each
fn read() -> Value {
    let outputs = json_of(&["niri", "msg", "-j", "outputs"]);
    let mut screens: Vec<Value> = outputs
        .as_object()
        .map(|o| {
            o.values()
                .map(|s| {
                    let mode =
                        s["current_mode"].as_u64().and_then(|i| s["modes"].get(i as usize)).cloned().unwrap_or(Value::Null);
                    json!({
                        "name": s["name"], "make": s["make"], "model": s["model"],
                        "on": !s["logical"].is_null(),
                        "width": mode["width"], "height": mode["height"],
                        "refresh": mode["refresh_rate"].as_u64().map(|r| (r as f64 / 1000.0).round()),
                        "scale": s["logical"]["scale"],
                        "transform": s["logical"]["transform"],
                    })
                })
                .collect()
        })
        .unwrap_or_default();
    screens.sort_by(|a, b| a["name"].as_str().cmp(&b["name"].as_str()));
    json!({
        "available": !outputs.is_null(),
        "screens": screens,
        "saved": json_of(&["display-save", "status"])["state"],
        // The built-in screen (null on a desktop) and the night light: off, auto (by the sun) or on (always warm)
        "brightness": brightness(&["brightnessctl", "-m", "-c", "backlight"]),
        "night": night(),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-display-scale", "eDP-1 1.5").unwrap(), ["niri", "msg", "output", "eDP-1", "scale", "1.5"]);
        assert_eq!(command("set-display", "save").unwrap(), ["display-save"]);
        assert_eq!(command("set-brightness", "40").unwrap(), ["brightnessctl", "-q", "-c", "backlight", "set", "40%"]);
        assert_eq!(command("set-night-light", "auto").unwrap(), ["bar-toggle", "night", "auto"]);
        for (s, v) in [
            ("set-brightness", "0"),
            ("set-brightness", "101"),
            ("set-brightness", "-5"),
            ("set-night-light", ""),
            ("set-night-light", "toggle"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
        for (s, v) in [
            ("set-display-scale", "eDP-1 9"),
            ("set-display-scale", "eDP;1 1"),
            ("set-display-scale", "eDP-1 1e0"),
            ("set-display", "off"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
