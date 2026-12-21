//! Workspaces: `fili-app-output json` (the applications and the numbered workspaces), `set APP MONITOR`,
//! `set-workspace APP NAME`, `layout APP MODE`, `forget APP`, `numbered [COUNT MONITOR]...`. The displays come from
//! `niri msg -j outputs`; a display is named "make model serial", as niri matches it.

use super::Pane;
use crate::commands::{fields, ident, json_of, line, text_arg};
use serde_json::{Value, json};

pub const PANE: Pane = Pane {
    id: "workspaces",
    needs: &["fili-app-output"],
    settings: &["set-numbering", "set-app-target", "set-app-layout", "set-app-forget"],
    command,
    read,
};

fn count(v: &str) -> bool {
    matches!(v.parse::<u8>(), Ok(1..=9))
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    let f = fields(value);
    match (setting, f.as_slice()) {
        // off, or COUNT<TAB>MONITOR<TAB>COUNT<TAB>MONITOR... (left to right)
        ("set-numbering", ["off"]) => Some(line(&["fili-app-output", "numbered"])),
        ("set-numbering", pairs) if pairs.len() % 2 == 0 && pairs.chunks(2).all(|p| count(p[0]) && text_arg(p[1])) => {
            let mut w = line(&["fili-app-output", "numbered"]);
            w.extend(pairs.iter().map(|s| s.to_string()));
            Some(w)
        }
        // APP o:MONITOR or APP w:WORKSPACE
        ("set-app-target", [v]) => {
            match v.split_once(' ').filter(|(app, _)| ident(app)).map(|(app, t)| (app, t.trim().split_at_checked(2))) {
                Some((app, Some(("o:", m)))) if text_arg(m) => Some(line(&["fili-app-output", "set", app, m])),
                Some((app, Some(("w:", w)))) if ident(w) => Some(line(&["fili-app-output", "set-workspace", app, w])),
                _ => None,
            }
        }
        ("set-app-layout", [v]) => {
            let (app, mode) = v.split_once(' ')?;
            (ident(app) && matches!(mode, "left" | "right" | "full" | "float" | "none"))
                .then(|| line(&["fili-app-output", "layout", app, mode]))
        }
        ("set-app-forget", [app]) if ident(app) => Some(line(&["fili-app-output", "forget", app])),
        _ => None,
    }
}

fn read() -> Value {
    json!({ "conf": json_of(&["fili-app-output", "json"]), "outputs": json_of(&["niri", "msg", "-j", "outputs"]) })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-numbering", "off").unwrap(), ["fili-app-output", "numbered"]);
        assert_eq!(
            command("set-numbering", "3\tApple Built-in Unknown\t2\tDell U2720Q ABC").unwrap()[2..],
            ["3", "Apple Built-in Unknown", "2", "Dell U2720Q ABC"]
        );
        assert_eq!(
            command("set-app-target", "fili-im o:Dell U2720Q ABC").unwrap(),
            ["fili-app-output", "set", "fili-im", "Dell U2720Q ABC"]
        );
        assert_eq!(command("set-app-target", "fili-im w:2").unwrap(), ["fili-app-output", "set-workspace", "fili-im", "2"]);
        assert_eq!(command("set-app-layout", "fili-im float").unwrap(), ["fili-app-output", "layout", "fili-im", "float"]);
        for (s, v) in
            [("set-numbering", "12\tX"), ("set-numbering", "3"), ("set-app-target", "a/b o:X"), ("set-app-layout", "app tiled")]
        {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
