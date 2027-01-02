//! Displays: `niri msg -j outputs` (the screens: place, mode, scale, rotation) and `display-save status` (whether the layout
//! of these screens is kept). The changes go through `niri msg output`, run by `fili-settings display` (src/screens.rs): a
//! resolution, a rotation or a screen turned off can leave nothing to see, so they are taken back after 15 seconds unless
//! `set-display confirm` keeps them (`revert` goes back at once). The places of all the screens are set together. `save`
//! keeps the layout (`display-save`, a kanshi profile); the saved profiles are listed and can be moved to the trash
//! (`display-save remove FILE`). `reset` puts the screens side by side (`display-save reset`), `identify` shows each one's
//! name on it (`fili-shell identify`).

use super::Pane;
use crate::commands::{json_of, line, on_off, text_arg, text_of};
use crate::screens;
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "displays",
    needs: &["niri"],
    settings: &[
        "set-display-layout",
        "set-display-mode",
        "set-display-scale",
        "set-display-rotation",
        "set-display-power",
        "set-display-vrr",
        "set-display",
        "set-brightness",
        "set-night-light",
    ],
    command,
    read,
};

/// eDP-1, DP-3, HDMI-A-1
fn output(v: &str) -> bool {
    v.starts_with(|c: char| c.is_ascii_alphabetic()) && v.len() <= 32 && v.chars().all(|c| c.is_ascii_alphanumeric() || c == '-')
}

fn scale(v: &str) -> bool {
    v.len() <= 5 && v.chars().all(|c| c.is_ascii_digit() || c == '.') && v.parse::<f64>().is_ok_and(|s| (0.5..=4.0).contains(&s))
}

/// 2560x1440@59.951
fn mode(v: &str) -> bool {
    let number = |n: &str| (3..=5).contains(&n.len()) && n.chars().all(|c| c.is_ascii_digit());
    v.split_once('@').is_some_and(|(size, hz)| {
        size.split_once('x').is_some_and(|(w, h)| number(w) && number(h))
            && hz.len() <= 8
            && hz.chars().all(|c| c.is_ascii_digit() || c == '.')
            && hz.parse::<f64>().is_ok_and(|r| r >= 1.0)
    })
}

fn rotation(v: &str) -> bool {
    matches!(v, "normal" | "90" | "180" | "270" | "flipped" | "flipped-90" | "flipped-180" | "flipped-270")
}

/// OUTPUT X Y, for each screen that is on
fn layout(words: &[&str]) -> bool {
    let place = |v: &str| v.parse::<i32>().is_ok_and(|p| p.abs() <= 65536 && !v.starts_with('+'));
    !words.is_empty() && words.len() % 3 == 0 && words.chunks(3).all(|p| output(p[0]) && place(p[1]) && place(p[2]))
}

/// A profile file of display-save, by its name in ~/.config/kanshi/profiles.d (display-save refuses any other)
fn profile(v: &str) -> bool {
    text_arg(v) && v.ends_with(".conf") && !v.contains('/') && !v.contains(char::is_whitespace)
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
        ("set-display-scale", [o, s]) if output(o) && scale(s) => Some(screens::words(&["set", o, "scale", s])),
        ("set-display-layout", places) if layout(places) => Some(screens::words(&[&["layout"], places].concat())),
        ("set-display-mode", [o, m]) if output(o) && mode(m) => Some(screens::words(&["try", o, "mode", m])),
        ("set-display-rotation", [o, r]) if output(o) && rotation(r) => Some(screens::words(&["try", o, "transform", r])),
        ("set-display-power", [o, "off"]) if output(o) => Some(screens::words(&["try", o, "off"])),
        ("set-display-power", [o, "on"]) if output(o) => Some(screens::words(&["on", o])),
        ("set-display-vrr", [o, v]) if output(o) && on_off(v) => Some(screens::words(&["set", o, "vrr", v])),
        ("set-display", ["save"]) => Some(line(&["display-save"])),
        ("set-display", [v @ ("confirm" | "revert" | "reset")]) => Some(screens::words(&[v])),
        ("set-display", ["identify"]) => Some(line(&["fili-shell", "identify"])),
        ("set-display", ["remove", file]) if profile(file) => Some(line(&["display-save", "remove", file])),
        ("set-brightness", [p]) if percent(p) => Some(line(&["brightnessctl", "-q", "-c", "backlight", "set", &format!("{p}%")])),
        ("set-night-light", [m @ ("off" | "auto" | "on")]) => Some(line(&["bar-toggle", "night", m])),
        _ => None,
    }
}

/// The resolutions of a screen, largest first, each with its refresh rates, fastest first: [{width, height, rates: [{hz,
/// mode}]}]. `mode` is what set-display-mode takes. Rates that round to the same number are one choice: the one in use, else
/// the fastest.
fn modes(s: &Value) -> Vec<Value> {
    let size = |m: &Value| (m["width"].as_u64().unwrap_or(0), m["height"].as_u64().unwrap_or(0));
    let rate = |m: &Value| m["refresh_rate"].as_u64().unwrap_or(0);
    let hz = |m: &Value| (rate(m) as f64 / 1000.0).round() as u64;
    let current = s["current_mode"].as_u64().and_then(|i| s["modes"].get(i as usize));
    let mut all: Vec<&Value> = s["modes"].as_array().into_iter().flatten().collect();
    all.sort_by_key(|m| {
        let (w, h) = size(m);
        std::cmp::Reverse((w * h, w, hz(m), current == Some(*m), rate(m)))
    });
    all.dedup_by_key(|m| (size(m), hz(m)));
    all.chunk_by(|a, b| size(a) == size(b))
        .map(|same| {
            let rates: Vec<Value> = same.iter().map(|m| json!({ "hz": hz(m), "mode": screens::mode(m) })).collect();
            json!({ "width": same[0]["width"], "height": same[0]["height"], "rates": rates })
        })
        .collect()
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
                        "mode": if mode.is_null() { Value::Null } else { screens::mode(&mode).into() },
                        "modes": modes(s),
                        "scale": s["logical"]["scale"],
                        "transform": s["logical"]["transform"].as_str().map(screens::transform),
                        "vrr": if s["vrr_supported"] == true { s["vrr_enabled"].clone() } else { Value::Null },
                        // Its place and its size on the desktop, in logical pixels (null when it is off)
                        "area": s["logical"].as_object().map(|l| json!({ "x": l["x"], "y": l["y"], "w": l["width"], "h": l["height"] })),
                    })
                })
                .collect()
        })
        .unwrap_or_default();
    if let Some(known) = outputs.as_object() {
        let known: Vec<&str> = known.values().filter_map(|s| s["name"].as_str()).collect();
        screens.extend(screens::undetected(&known).into_iter().map(|n| json!({ "name": n, "on": false, "undetected": true })));
    }
    screens.sort_by(|a, b| a["name"].as_str().cmp(&b["name"].as_str()));
    let status = json_of(&["display-save", "status"]);
    // The saved profiles: the file, the screens it is for, whether it places the screens now, whether it was written by hand
    let profiles: Vec<Value> = status["profiles"]
        .as_array()
        .map(|l| {
            l.iter()
                .map(|p| json!({ "file": p["file"], "screens": p["screens"], "current": p["current"], "manual": p["manual"] }))
                .collect()
        })
        .unwrap_or_default();
    json!({
        "available": !outputs.is_null(),
        "screens": screens,
        // A change taken back in `left` seconds unless it is confirmed: {output, left}
        "pending": screens::pending(),
        "saved": status["state"],
        "profiles": profiles,
        // The built-in screen (null on a desktop) and the night light: off, auto (by the sun) or on (always warm)
        "brightness": brightness(&["brightnessctl", "-m", "-c", "backlight"]),
        "night": night(),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    /// The words after the program, which is the test itself here
    fn own(setting: &str, value: &str) -> String {
        command(setting, value).unwrap()[1..].join(" ")
    }

    #[test]
    fn screens() {
        assert_eq!(own("set-display-scale", "eDP-1 1.5"), "display set eDP-1 scale 1.5");
        assert_eq!(own("set-display-mode", "DP-3 2560x1440@59.951"), "display try DP-3 mode 2560x1440@59.951");
        assert_eq!(own("set-display-rotation", "DP-3 90"), "display try DP-3 transform 90");
        assert_eq!(own("set-display-power", "DP-3 off"), "display try DP-3 off");
        assert_eq!(own("set-display-power", "DP-3 on"), "display on DP-3");
        assert_eq!(own("set-display-vrr", "DP-3 on"), "display set DP-3 vrr on");
        assert_eq!(own("set-display-layout", "DP-3 -2560 0 eDP-1 0 0"), "display layout DP-3 -2560 0 eDP-1 0 0");
        assert_eq!(own("set-display", "confirm"), "display confirm");
        assert_eq!(own("set-display", "reset"), "display reset");
        for (s, v) in [
            ("set-display-mode", "DP-3 2560x1440"),
            ("set-display-mode", "DP-3 1x1@60"),
            ("set-display-mode", "DP-3 2560x1440@nan"),
            ("set-display-rotation", "DP-3 45"),
            ("set-display-power", "DP-3 toggle"),
            ("set-display-power", "--help off"),
            ("set-display-layout", ""),
            ("set-display-layout", "DP-3 0"),
            ("set-display-layout", "DP-3 0 x"),
            ("set-display-layout", "DP-3 0 0 eDP-1"),
            ("set-display", "arrange"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }

    #[test]
    fn resolutions_with_their_rates() {
        let m = |w: u32, h: u32, r: u32| serde_json::json!({ "width": w, "height": h, "refresh_rate": r });
        let s = serde_json::json!({ "current_mode": 3, "modes": [
            m(1920, 1080, 60000), m(2560, 1440, 59951), m(1920, 1080, 75000), m(1920, 1080, 59940), m(1920, 1080, 50000)] });
        let got: Vec<String> = super::modes(&s)
            .iter()
            .map(|r| r["rates"].as_array().unwrap().iter().map(|x| x["mode"].as_str().unwrap()).collect::<Vec<_>>().join(" "))
            .collect();
        assert_eq!(got, ["2560x1440@59.951", "1920x1080@75.000 1920x1080@59.940 1920x1080@50.000"]);
    }

    #[test]
    fn changes() {
        assert_eq!(command("set-display", "save").unwrap(), ["display-save"]);
        assert_eq!(command("set-display", "identify").unwrap(), ["fili-shell", "identify"]);
        assert_eq!(command("set-display", "remove A-B.conf").unwrap(), ["display-save", "remove", "A-B.conf"]);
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
            ("set-display", "remove ../x.conf"),
            ("set-display", "remove x.txt"),
            ("set-display", "remove --all.conf"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
