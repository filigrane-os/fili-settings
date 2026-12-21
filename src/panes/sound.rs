//! Sound: `fili-sound status --json` (the outputs and inputs, their volume), `default ID`, `volume ID|output|input PERCENT`,
//! `mute ID|output|input on|off`.

use super::Pane;
use crate::commands::{json_of, line};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "sound",
    needs: &["fili-sound"],
    settings: &["set-sound-output", "set-sound-input", "set-volume", "set-mute"],
    command,
    read,
};

/// A device id of wpctl, or the default output or input
fn target(v: &str) -> bool {
    matches!(v, "output" | "input") || id(v)
}

fn id(v: &str) -> bool {
    !v.is_empty() && v.len() <= 9 && v.chars().all(|c| c.is_ascii_digit())
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-sound-output" | "set-sound-input", [d]) if id(d) => Some(line(&["fili-sound", "default", d])),
        ("set-volume", [d, p]) if target(d) && p.parse::<u16>().is_ok_and(|p| p <= 150) => {
            Some(line(&["fili-sound", "volume", d, p]))
        }
        ("set-mute", [d, s @ ("on" | "off")]) if target(d) => Some(line(&["fili-sound", "mute", d, s])),
        _ => None,
    }
}

fn read() -> Value {
    let status = json_of(&["fili-sound", "status", "--json"]);
    if status.is_null() { json!({ "available": false, "failed": true, "outputs": [], "inputs": [] }) } else { status }
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-sound-output", "75").unwrap(), ["fili-sound", "default", "75"]);
        assert_eq!(command("set-volume", "output 40").unwrap(), ["fili-sound", "volume", "output", "40"]);
        assert_eq!(command("set-mute", "52 on").unwrap(), ["fili-sound", "mute", "52", "on"]);
        for (s, v) in
            [("set-volume", "output 151"), ("set-volume", "@DEFAULT@ 3"), ("set-sound-input", "x"), ("set-mute", "output maybe")]
        {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
