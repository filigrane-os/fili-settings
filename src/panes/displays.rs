//! Displays: `niri msg -j outputs` (the screens, their mode and scale) and `display-save status` (whether the layout of
//! these screens is kept). A change of scale goes through `niri msg output NAME scale X`, applied at once; `save` keeps the
//! layout (`display-save`, a kanshi profile). Resolution, rotation, position and turning a screen off can leave nothing
//! to see: they stay in the displays panel of the bar (`arrange`), which takes them back after 15 seconds unless confirmed.

use super::Pane;
use crate::commands::{json_of, line};
use serde_json::{Value, json};

pub const PANE: Pane = Pane { id: "displays", settings: &["set-display-scale", "set-display"], command, read };

/// eDP-1, DP-3, HDMI-A-1
fn output(v: &str) -> bool {
    !v.is_empty() && v.len() <= 32 && v.chars().all(|c| c.is_ascii_alphanumeric() || c == '-')
}

fn scale(v: &str) -> bool {
    v.len() <= 5 && v.chars().all(|c| c.is_ascii_digit() || c == '.') && v.parse::<f64>().is_ok_and(|s| (0.5..=4.0).contains(&s))
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-display-scale", [o, s]) if output(o) && scale(s) => Some(line(&["niri", "msg", "output", o, "scale", s])),
        ("set-display", ["save"]) => Some(line(&["display-save"])),
        ("set-display", ["arrange"]) => Some(line(&["fili-shell", "panel", "display"])),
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
    json!({ "available": !outputs.is_null(), "screens": screens, "saved": json_of(&["display-save", "status"])["state"] })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-display-scale", "eDP-1 1.5").unwrap(), ["niri", "msg", "output", "eDP-1", "scale", "1.5"]);
        assert_eq!(command("set-display", "save").unwrap(), ["display-save"]);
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
