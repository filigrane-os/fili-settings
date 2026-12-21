//! Region: `fili-region` (formats, time zone, automatic time zone, network time, date and time set by hand).

use super::Pane;
use crate::commands::{json_of, line, on_off, output, text_of, word};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "region",
    needs: &["fili-region"],
    settings: &["set-format", "set-timezone", "set-auto-timezone", "set-network-time", "set-date-time"],
    command,
    read,
};

/// A time zone of the tz database: Europe/Paris, America/Argentina/Buenos_Aires, Etc/GMT+2, UTC
fn zone(v: &str) -> bool {
    !v.is_empty()
        && v.len() <= 64
        && !v.starts_with(['-', '/'])
        && !v.contains("..")
        && v.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '/' | '_' | '-' | '+'))
}

/// "YYYY-MM-DD HH:MM"
fn date_time(v: &str) -> bool {
    let b = v.as_bytes();
    b.len() == 16
        && b.iter().enumerate().all(|(i, c)| match i {
            4 | 7 => *c == b'-',
            10 => *c == b' ',
            13 => *c == b':',
            _ => c.is_ascii_digit(),
        })
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match setting {
        "set-format" if word(value) => Some(line(&["fili-region", "set", value])),
        "set-timezone" if zone(value) => Some(line(&["fili-region", "zone-set", value])),
        "set-auto-timezone" if on_off(value) => Some(line(&["fili-region", "auto", value])),
        "set-network-time" if on_off(value) => Some(line(&["fili-region", "ntp", value])),
        "set-date-time" if date_time(value) => Some(line(&["fili-region", "time-set", value])),
        _ => None,
    }
}

fn read() -> Value {
    // zones: zone, country code, place, a line each (tab-separated)
    let zones: Value = output(&["fili-region", "zones"]).map_or(Value::Null, |t| {
        t.lines()
            .filter_map(|l| {
                let mut f = l.split('\t');
                let id = f.next()?.trim();
                (!id.is_empty()).then(|| json!({ "id": id, "country": f.next().unwrap_or(""), "place": f.next().unwrap_or("") }))
            })
            .collect()
    });
    json!({
        "format": text_of(&["fili-region", "get"]),
        "formats": json_of(&["fili-region", "list"]),
        "zone": text_of(&["fili-region", "zone"]),
        "zones": zones,
        "time": json_of(&["fili-region", "time"]),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-format", "fr_CH").unwrap(), ["fili-region", "set", "fr_CH"]);
        assert_eq!(command("set-timezone", "America/Argentina/Buenos_Aires").unwrap()[2], "America/Argentina/Buenos_Aires");
        assert_eq!(command("set-date-time", "2026-12-21 18:05").unwrap(), ["fili-region", "time-set", "2026-12-21 18:05"]);
        for (s, v) in [
            ("set-timezone", "../../etc/passwd"),
            ("set-timezone", "-x"),
            ("set-date-time", "tomorrow"),
            ("set-network-time", "yes"),
        ] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
