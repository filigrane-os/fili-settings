//! What the window shows, for whoever asks (`fili-context`, Mod+Y: "this setting" means something to the assistant). The
//! file `$XDG_RUNTIME_DIR/fili/context/<pid>.json` is written, atomically, on each change and removed on exit
//! (docs/api.md of the distribution).

use serde_json::{Value, json};
use std::{fs, path::PathBuf};

fn path() -> Option<PathBuf> {
    Some(PathBuf::from(std::env::var_os("XDG_RUNTIME_DIR")?).join("fili/context").join(format!("{}.json", std::process::id())))
}

/// `state`: the open pane (or "home"), the search text, what the pane shows, whether a change runs and what failed
pub fn publish(state: &str) {
    let (Some(p), Ok(Value::Object(mut s))) = (path(), serde_json::from_str::<Value>(state)) else { return };
    s.insert("app".into(), json!("Réglages"));
    s.insert("pid".into(), json!(std::process::id()));
    s.insert(
        "about".into(),
        json!("Réglages gathers the settings of Filigrane; it keeps none of its own: each pane reads and changes a setting through the command that owns it (fili-theme, fili-lang, fili-power-profile, bar-toggle idle, fili-update). `pane` is the open pane, `values` what it shows. Read with `fili-settings get PANE`; change with `fili-settings set SETTING VALUE` or the set-* actions (`fili-settings ctl actions`). Changing the update channel or turning automatic updates on asks for the administrator password."),
    );
    let text = Value::Object(s).to_string();
    if text.len() > 60_000 {
        return;
    }
    if let Some(dir) = p.parent() {
        let _ = fs::create_dir_all(dir);
    }
    let tmp = p.with_extension("json.new");
    if fs::write(&tmp, text).is_ok() {
        let _ = fs::rename(&tmp, &p);
    }
}

pub fn clear() {
    if let Some(p) = path() {
        let _ = fs::remove_file(p);
    }
}
