//! Default applications: `fili-defaults list` (kind, name, application), `candidates KIND`, `set KIND APP`, and the
//! editors of "Edit with" (`editors`, `editor-add APP`, `editor-rm APP`) chosen among `fili-defaults apps`.

use super::Pane;
use crate::commands::{ident, line, output};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "defaults",
    needs: &["fili-defaults"],
    settings: &["set-default-app", "set-editor-add", "set-editor-remove"],
    command,
    read,
};

fn desktop(v: &str) -> bool {
    ident(v) && v.ends_with(".desktop")
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-default-app", [kind, app]) if ident(kind) && desktop(app) => Some(line(&["fili-defaults", "set", kind, app])),
        ("set-editor-add", [app]) if desktop(app) => Some(line(&["fili-defaults", "editor-add", app])),
        ("set-editor-remove", [app]) if desktop(app) => Some(line(&["fili-defaults", "editor-rm", app])),
        _ => None,
    }
}

/// Tab-separated lines as [{fields[0]: column 0, ...}]
fn table(words: &[&str], fields: &[&str]) -> Option<Vec<Value>> {
    output(words).map(|t| {
        t.lines()
            .filter(|l| !l.is_empty())
            .map(|l| {
                let cols: Vec<&str> = l.split('\t').collect();
                let mut o = serde_json::Map::new();
                for (i, f) in fields.iter().enumerate() {
                    o.insert(f.to_string(), Value::from(*cols.get(i).or(cols.first()).unwrap_or(&"")));
                }
                Value::Object(o)
            })
            .collect()
    })
}

fn read() -> Value {
    let kinds = table(&["fili-defaults", "list"], &["id", "name", "app"]).map(|kinds| {
        kinds
            .into_iter()
            .map(|mut k| {
                let id = k["id"].as_str().unwrap_or_default().to_string();
                k["candidates"] = table(&["fili-defaults", "candidates", &id], &["id", "name"]).map_or(Value::Null, Value::from);
                k
            })
            .collect::<Vec<_>>()
    });
    json!({
        "kinds": kinds,
        "editors": table(&["fili-defaults", "editors"], &["id", "name"]),
        "apps": table(&["fili-defaults", "apps"], &["id", "name"]),
    })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(
            command("set-default-app", "browser firefox.desktop").unwrap(),
            ["fili-defaults", "set", "browser", "firefox.desktop"]
        );
        assert_eq!(command("set-editor-remove", "gimp.desktop").unwrap(), ["fili-defaults", "editor-rm", "gimp.desktop"]);
        for (s, v) in [("set-default-app", "browser"), ("set-default-app", "browser /bin/sh"), ("set-editor-add", "--any")] {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
