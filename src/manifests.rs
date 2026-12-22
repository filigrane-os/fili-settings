//! Panes declared by applications: `shell/settings/<id>.toml`, installed to `<data dir>/filigrane/shell/settings/` (or
//! `~/.config/filigrane/settings/<id>.toml` for one's own, which wins). A manifest has rows only (switch, select, radio,
//! button, list, note): each row reads its value with a command (`get`) and changes it with another (`set`), run without a
//! shell. No code of the application runs in the window. Réglages names no application: the format is in `docs/api.md`
//! of the distribution, and `scripts/fili-settings-lint` checks it with the same rules as `problems` here.
//!
//! A row's change is the setting `set:<id>.<row>`: `fili-settings set set:fili-file.spare on`, the action of the same name
//! of ctl. A manifest named like a pane of the window (`updates`) takes its place: the application then owns its pane.

use crate::commands::{find, output};
use serde::Deserialize;
use serde_json::{Map, Value, json};
use std::path::PathBuf;
use std::sync::OnceLock;

pub const CATEGORIES: &[&str] = &["personal", "hardware", "network", "system", "applications"];
const KINDS: &[&str] = &["switch", "select", "radio", "button", "list", "note"];

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Manifest {
    pub v: u32,
    pub name: String,
    pub name_fr: Option<String>,
    pub icon: Option<String>,
    pub category: String,
    #[serde(default)]
    pub keywords: Vec<String>,
    #[serde(default)]
    pub keywords_fr: Vec<String>,
    pub program: String,
    pub open: Option<String>,
    pub open_label: Option<String>,
    pub open_label_fr: Option<String>,
    #[serde(default)]
    pub row: Vec<Row>,
    /// The file name without `.toml`: the id of the pane
    #[serde(skip)]
    pub id: String,
}

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Row {
    pub id: Option<String>,
    pub kind: String,
    pub section: Option<String>,
    pub section_fr: Option<String>,
    pub label: Option<String>,
    pub label_fr: Option<String>,
    pub note: Option<String>,
    pub note_fr: Option<String>,
    /// Shown dimmed and indented while the switch row of this id is off
    pub when: Option<String>,
    /// A note row with `get` is a warning: shown in its colour when the command prints something
    #[serde(default)]
    pub warn: bool,
    pub get: Option<String>,
    /// A field of the JSON `get` prints (`frequency`, `last.ok`)
    pub key: Option<String>,
    pub set: Option<String>,
    /// What `%v` becomes for a switch turned on and off
    pub on: Option<String>,
    pub off: Option<String>,
    #[serde(default)]
    pub values: Vec<Choice>,
    /// A list: the command printing its items, a JSON array of {id, label, note, on, group}
    pub items: Option<String>,
    #[serde(default)]
    pub actions: Vec<ItemAction>,
}

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Choice {
    pub value: String,
    pub label: Option<String>,
    pub label_fr: Option<String>,
    pub note: Option<String>,
    pub note_fr: Option<String>,
}

#[derive(Debug, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ItemAction {
    pub id: String,
    pub label: String,
    pub label_fr: Option<String>,
    pub run: String,
}

impl Row {
    fn on_value(&self) -> &str {
        self.on.as_deref().unwrap_or("on")
    }
    fn off_value(&self) -> &str {
        self.off.as_deref().unwrap_or("off")
    }
}

// ---- Finding them ------------------------------------------------------------------------------------------------------

fn folders() -> Vec<PathBuf> {
    let env = |k: &str| std::env::var(k).ok().filter(|v| !v.is_empty());
    let home = env("HOME").unwrap_or_default();
    let config = env("XDG_CONFIG_HOME").unwrap_or_else(|| format!("{home}/.config"));
    let data = env("XDG_DATA_HOME").unwrap_or_else(|| format!("{home}/.local/share"));
    let dirs = env("XDG_DATA_DIRS").unwrap_or_else(|| "/usr/local/share:/usr/share".into());
    std::iter::once(PathBuf::from(config).join("filigrane/settings"))
        .chain(
            std::iter::once(data)
                .chain(dirs.split(':').map(String::from))
                .filter(|d| !d.is_empty())
                .map(|d| PathBuf::from(d).join("filigrane/shell/settings")),
        )
        .collect()
}

/// A manifest read and checked: the problems of a file that is not one, else the manifest
pub fn parse(id: &str, text: &str) -> Result<Manifest, Vec<String>> {
    let mut m: Manifest = toml::from_str(text).map_err(|e| vec![e.message().to_string()])?;
    m.id = id.to_string();
    let p = problems(&m);
    if p.is_empty() { Ok(m) } else { Err(p) }
}

/// Every valid manifest whose program is installed, the first file of an id winning, read once. A file with a problem is
/// left out with a warning in the log.
pub fn all() -> &'static [Manifest] {
    static ALL: OnceLock<Vec<Manifest>> = OnceLock::new();
    ALL.get_or_init(|| {
        let mut found: Vec<Manifest> = Vec::new();
        let mut seen = std::collections::HashSet::new();
        for folder in folders() {
            let Ok(read) = std::fs::read_dir(&folder) else { continue };
            let mut files: Vec<PathBuf> =
                read.flatten().map(|e| e.path()).filter(|p| p.extension().is_some_and(|e| e == "toml")).collect();
            files.sort();
            for f in files {
                let id = f.file_stem().map(|s| s.to_string_lossy().to_string()).unwrap_or_default();
                if !seen.insert(id.clone()) {
                    continue;
                }
                match std::fs::read_to_string(&f).map_err(|e| vec![e.to_string()]).and_then(|t| parse(&id, &t)) {
                    Ok(m) if find(&m.program).is_some() => found.push(m),
                    Ok(_) => {}
                    Err(p) => log::warn!("{}: {}", f.display(), p.join("; ")),
                }
            }
        }
        found
    })
}

pub fn get(id: &str) -> Option<&'static Manifest> {
    all().iter().find(|m| m.id == id)
}

// ---- The rules of the format -------------------------------------------------------------------------------------------

fn name_ok(v: &str) -> bool {
    !v.is_empty() && v.len() <= 40 && v.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '-')
}

fn line_ok(v: &str, max: usize) -> bool {
    !v.trim().is_empty() && v.chars().count() <= max && !v.chars().any(char::is_control)
}

fn value_ok(v: &str) -> bool {
    !v.is_empty() && v.len() <= 64 && !v.starts_with('-') && v.chars().all(|c| c.is_ascii_alphanumeric() || "._:@+-".contains(c))
}

/// A command line: words split on spaces, the first a program name (or an absolute path), only the placeholders allowed
fn command_problems(what: &str, line: &str, allowed: &[&str]) -> Vec<String> {
    let words: Vec<&str> = line.split_whitespace().collect();
    let mut p = Vec::new();
    match words.first() {
        None => p.push(format!("{what}: empty command")),
        Some(w) if !(w.starts_with('/') || w.chars().all(|c| c.is_ascii_alphanumeric() || "._+-".contains(c))) => {
            p.push(format!("{what}: {w} is not a program name"))
        }
        _ => {}
    }
    for w in &words {
        let mut rest = *w;
        while let Some(at) = rest.find('%') {
            let tail = &rest[at..];
            let ph = ["%v", "%id"].into_iter().find(|ph| tail.starts_with(ph));
            match ph {
                Some(ph) if allowed.contains(&ph) => rest = &tail[ph.len()..],
                Some(ph) => {
                    p.push(format!("{what}: {ph} has no meaning here"));
                    break;
                }
                None => {
                    p.push(format!("{what}: unknown placeholder in {w}"));
                    break;
                }
            }
        }
    }
    p
}

/// What is wrong with a manifest (empty: nothing)
pub fn problems(m: &Manifest) -> Vec<String> {
    let mut p = Vec::new();
    if m.v != 1 {
        p.push(format!("v: {} is not a version of the format (1)", m.v));
    }
    if !name_ok(&m.id) {
        p.push(format!("{}: the file name is lowercase letters, digits and hyphens", m.id));
    }
    for (k, v) in [("name", Some(&m.name)), ("name_fr", m.name_fr.as_ref())] {
        if v.is_some_and(|v| !line_ok(v, 40)) {
            p.push(format!("{k}: 1-40 characters on one line"));
        }
    }
    if !CATEGORIES.contains(&m.category.as_str()) {
        p.push(format!("category: one of {}", CATEGORIES.join(", ")));
    }
    if let Some(icon) = &m.icon
        && !(name_ok(icon) || icon.starts_with('/') && icon.ends_with(".svg"))
    {
        p.push("icon: a FiliIcon name or the absolute path of an SVG".into());
    }
    if m.keywords.iter().chain(&m.keywords_fr).any(|k| !line_ok(k, 40)) {
        p.push("keywords: words of 1-40 characters".into());
    }
    if !(m.program.chars().all(|c| c.is_ascii_alphanumeric() || "._+-".contains(c)) && !m.program.is_empty()) {
        p.push("program: the name of a program on PATH".into());
    }
    if let Some(open) = &m.open {
        p.extend(command_problems("open", open, &[]));
    }
    for (k, v) in [("open_label", &m.open_label), ("open_label_fr", &m.open_label_fr)] {
        if v.as_ref().is_some_and(|v| !line_ok(v, 60)) {
            p.push(format!("{k}: 1-60 characters on one line"));
        }
    }
    if m.row.is_empty() {
        p.push("no [[row]]".into());
    }
    if m.row.len() > 40 {
        p.push("more than 40 rows".into());
    }
    let mut ids = std::collections::HashSet::new();
    for (i, r) in m.row.iter().enumerate() {
        let at = format!("row {}", i + 1);
        if !KINDS.contains(&r.kind.as_str()) {
            p.push(format!("{at}: kind is one of {}", KINDS.join(", ")));
            continue;
        }
        let note = r.kind == "note";
        match &r.id {
            Some(id) if !name_ok(id) => p.push(format!("{at}: id is lowercase letters, digits and hyphens")),
            Some(id) if !ids.insert(id.clone()) => p.push(format!("{at}: id {id} is used twice")),
            None if !note => p.push(format!("{at}: a {} needs an id", r.kind)),
            _ => {}
        }
        for (k, v, max) in [
            ("label", &r.label, 80),
            ("label_fr", &r.label_fr, 80),
            ("section", &r.section, 40),
            ("section_fr", &r.section_fr, 40),
        ] {
            if v.as_ref().is_some_and(|v| !line_ok(v, max)) {
                p.push(format!("{at}: {k}: 1-{max} characters on one line"));
            }
        }
        for (k, v) in [("note", &r.note), ("note_fr", &r.note_fr)] {
            if v.as_ref().is_some_and(|v| v.trim().is_empty() || v.chars().count() > 400) {
                p.push(format!("{at}: {k}: 1-400 characters"));
            }
        }
        // A note is its text; radio cards carry their own labels under the title of their section
        if r.label.is_none() && !(note && (r.note.is_some() || r.get.is_some())) && !(r.kind == "radio" && r.section.is_some()) {
            p.push(format!("{at}: a label"));
        }
        if let Some(w) = &r.when
            && !m.row.iter().take(i).any(|o| o.kind == "switch" && o.id.as_ref() == Some(w))
        {
            p.push(format!("{at}: when names a switch row above it"));
        }
        let reads = matches!(r.kind.as_str(), "switch" | "select" | "radio");
        if reads && r.get.is_none() {
            p.push(format!("{at}: a {} needs get", r.kind));
        }
        if let Some(get) = &r.get {
            p.extend(command_problems(&format!("{at}: get"), get, &[]));
        }
        if r.key.as_ref().is_some_and(|k| {
            k.is_empty()
                || !k.split('.').all(|s| !s.is_empty() && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '_' || c == '-'))
        }) {
            p.push(format!("{at}: key is a field name, dotted for a field of a field"));
        }
        if r.key.is_some() && r.get.is_none() {
            p.push(format!("{at}: key without get"));
        }
        match (r.kind.as_str(), &r.set) {
            ("note", Some(_)) => p.push(format!("{at}: a note changes nothing (no set)")),
            ("note", None) => {}
            ("button", Some(set)) => p.extend(command_problems(&format!("{at}: set"), set, &[])),
            ("list", Some(set)) => p.extend(command_problems(&format!("{at}: set"), set, &["%v", "%id"])),
            ("list", None) if r.actions.is_empty() => p.push(format!("{at}: a list needs set or actions")),
            ("list", None) => {}
            (_, Some(set)) => {
                p.extend(command_problems(&format!("{at}: set"), set, &["%v"]));
                if !set.contains("%v") {
                    p.push(format!("{at}: set needs %v"));
                }
            }
            (kind, None) => p.push(format!("{at}: a {kind} needs set")),
        }
        if r.warn && !(note && r.get.is_some()) {
            p.push(format!("{at}: warn is for a note with get"));
        }
        if (r.on.is_some() || r.off.is_some()) && !matches!(r.kind.as_str(), "switch" | "list") {
            p.push(format!("{at}: on and off are for a switch or a list"));
        }
        for v in [&r.on, &r.off].into_iter().flatten() {
            if !value_ok(v) {
                p.push(format!("{at}: on/off {v:?}: letters, digits and ._:@+-"));
            }
        }
        let chooses = matches!(r.kind.as_str(), "select" | "radio");
        if chooses && (r.values.is_empty() || r.values.len() > 20) {
            p.push(format!("{at}: a {} needs 1-20 values", r.kind));
        }
        if !chooses && !r.values.is_empty() {
            p.push(format!("{at}: values are for a select or a radio"));
        }
        let mut seen = std::collections::HashSet::new();
        for c in &r.values {
            if !value_ok(&c.value) || !seen.insert(&c.value) {
                p.push(format!("{at}: value {:?}: letters, digits and ._:@+-, once", c.value));
            }
            for v in [&c.label, &c.label_fr].into_iter().flatten() {
                if !line_ok(v, 60) {
                    p.push(format!("{at}: the label of {}: 1-60 characters", c.value));
                }
            }
            for v in [&c.note, &c.note_fr].into_iter().flatten() {
                if v.trim().is_empty() || v.chars().count() > 400 {
                    p.push(format!("{at}: the note of {}: 1-400 characters", c.value));
                }
            }
        }
        match (r.kind.as_str(), &r.items) {
            ("list", Some(items)) => p.extend(command_problems(&format!("{at}: items"), items, &[])),
            ("list", None) => p.push(format!("{at}: a list needs items")),
            (_, Some(_)) => p.push(format!("{at}: items are for a list")),
            _ => {}
        }
        if r.kind != "list" && !r.actions.is_empty() {
            p.push(format!("{at}: actions are for a list"));
        }
        let mut seen = std::collections::HashSet::new();
        for a in &r.actions {
            if !name_ok(&a.id) || matches!(a.id.as_str(), "on" | "off") || !seen.insert(&a.id) {
                p.push(format!("{at}: action {:?}: lowercase letters, digits and hyphens, once, not on or off", a.id));
            }
            for v in std::iter::once(&a.label).chain(&a.label_fr) {
                if !line_ok(v, 12) {
                    p.push(format!("{at}: the label of action {}: 1-12 characters", a.id));
                }
            }
            p.extend(command_problems(&format!("{at}: action {}", a.id), &a.run, &["%id"]));
            if !a.run.contains("%id") {
                p.push(format!("{at}: action {} needs %id", a.id));
            }
        }
    }
    p
}

// ---- Settings, commands and values -------------------------------------------------------------------------------------

/// `set:<pane>.<row>` of a manifest: the manifest and its row
fn row_of(setting: &str) -> Option<(&'static Manifest, &'static Row)> {
    let (pane, row) = setting.strip_prefix("set:")?.split_once('.')?;
    let m = get(pane)?;
    Some((m, m.row.iter().find(|r| r.id.as_deref() == Some(row) && r.kind != "note")?))
}

pub fn pane_of(setting: &str) -> Option<&'static str> {
    row_of(setting).map(|(m, _)| m.id.as_str())
}

/// The words of a command line, `~/` at the start of a word being the home folder, the placeholders replaced
fn words(line: &str, value: &str, item: &str) -> Vec<String> {
    let home = std::env::var("HOME").unwrap_or_default();
    line.split_whitespace()
        .map(|w| {
            let w = w.replace("%id", item).replace("%v", value);
            match w.strip_prefix("~/") {
                Some(rest) => format!("{home}/{rest}"),
                None => w,
            }
        })
        .collect()
}

/// The command of a change, None when the value is not one the row offers
pub fn command(setting: &str, value: &str) -> Option<Option<Vec<String>>> {
    let (_, r) = row_of(setting)?;
    let set = r.set.as_deref();
    Some(match r.kind.as_str() {
        "switch" => match value {
            "on" => set.map(|s| words(s, r.on_value(), "")),
            "off" => set.map(|s| words(s, r.off_value(), "")),
            _ => None,
        },
        "select" | "radio" if r.values.iter().any(|c| c.value == value) => set.map(|s| words(s, value, "")),
        "button" if value.is_empty() => set.map(|s| words(s, "", "")),
        "list" => {
            let (item, what) = value.split_once(' ').unwrap_or((value, ""));
            if !crate::commands::ident(item) {
                None
            } else {
                match what {
                    "on" => set.map(|s| words(s, r.on_value(), item)),
                    "off" => set.map(|s| words(s, r.off_value(), item)),
                    a => r.actions.iter().find(|x| x.id == a).map(|x| words(&x.run, "", item)),
                }
            }
        }
        _ => None,
    })
}

/// A field of a JSON value, dotted for a field of a field
fn pick<'a>(v: &'a Value, key: &str) -> Option<&'a Value> {
    key.split('.').try_fold(v, |v, k| v.get(k))
}

/// What a command printed: its JSON, else its text (null when it failed)
fn printed(line: &str, cache: &mut Map<String, Value>) -> Value {
    if let Some(v) = cache.get(line) {
        return v.clone();
    }
    let w = words(line, "", "");
    let refs: Vec<&str> = w.iter().map(String::as_str).collect();
    let v = output(&refs).map_or(Value::Null, |t| serde_json::from_str(&t).unwrap_or(Value::String(t)));
    cache.insert(line.to_string(), v.clone());
    v
}

/// What a manifest pane shows: {rows: {row: value}, items: {row: [...]}}. A switch is "on" or "off", a select or a radio
/// the value printed, a note with get the text printed; null when the command failed.
pub fn read(m: &Manifest) -> Value {
    let mut cache = Map::new();
    let mut rows = Map::new();
    let mut items = Map::new();
    for (i, r) in m.row.iter().enumerate() {
        let id = r.id.clone().unwrap_or_else(|| format!("row-{}", i + 1));
        if let Some(get) = &r.get {
            let mut v = printed(get, &mut cache);
            if let Some(k) = &r.key {
                v = pick(&v, k).cloned().unwrap_or(Value::Null);
            }
            let v = match (r.kind.as_str(), v) {
                (_, Value::Null) => Value::Null,
                ("switch", Value::Bool(b)) => Value::from(if b { "on" } else { "off" }),
                ("switch", v) => {
                    let t = text(&v);
                    Value::from(if t == r.on_value() || matches!(t.as_str(), "on" | "true" | "yes" | "1") { "on" } else { "off" })
                }
                (_, v) => Value::from(text(&v)),
            };
            rows.insert(id.clone(), v);
        }
        if let Some(list) = &r.items {
            let v = printed(list, &mut cache);
            items.insert(id, if v.is_array() { v } else { Value::Null });
        }
    }
    json!({ "rows": rows, "items": items })
}

fn text(v: &Value) -> String {
    match v {
        Value::String(s) => s.trim().to_string(),
        Value::Null => String::new(),
        v => v.to_string(),
    }
}

/// The manifests for the window, in the language of the window: [{id, label, icon, category, keywords, open, rows}]
pub fn for_window(fr: bool) -> Value {
    let pick = |en: &Option<String>, fr_: &Option<String>| -> Value {
        match (fr, fr_, en) {
            (true, Some(f), _) => Value::from(f.as_str()),
            (_, _, Some(e)) => Value::from(e.as_str()),
            _ => Value::Null,
        }
    };
    let list: Vec<Value> = all()
        .iter()
        .map(|m| {
            let keywords = if fr && !m.keywords_fr.is_empty() { &m.keywords_fr } else { &m.keywords };
            json!({
                "id": m.id,
                "label": pick(&Some(m.name.clone()), &m.name_fr),
                "icon": m.icon.clone().unwrap_or_else(|| "sliders-horizontal".into()),
                "category": m.category,
                "keywords": keywords.join(" "),
                "open": m.open.is_some(),
                "openLabel": pick(&m.open_label, &m.open_label_fr),
                "rows": m.row.iter().enumerate().map(|(i, r)| json!({
                    "id": r.id.clone().unwrap_or_else(|| format!("row-{}", i + 1)),
                    "kind": r.kind,
                    "section": pick(&r.section, &r.section_fr),
                    "label": pick(&r.label, &r.label_fr),
                    "note": pick(&r.note, &r.note_fr),
                    "when": r.when,
                    "warn": r.warn,
                    "values": r.values.iter().map(|c| json!({
                        "value": c.value,
                        "label": pick(&c.label, &c.label_fr).as_str().map(str::to_string).unwrap_or_else(|| c.value.clone()),
                        "note": pick(&c.note, &c.note_fr),
                    })).collect::<Vec<_>>(),
                    "actions": r.actions.iter().map(|a| json!({
                        "id": a.id, "label": pick(&Some(a.label.clone()), &a.label_fr),
                    })).collect::<Vec<_>>(),
                })).collect::<Vec<_>>(),
            })
        })
        .collect();
    Value::from(list)
}

/// Opens what the pane does not show (`open`), without waiting for it
pub fn open(id: &str) -> Result<(), String> {
    let m = get(id).ok_or_else(|| format!("unknown pane: {id}"))?;
    let line = m.open.as_deref().ok_or_else(|| format!("{id} has nothing to open"))?;
    let w = words(line, "", "");
    let program = find(&w[0]).ok_or_else(|| format!("{} is not installed", w[0]))?;
    let mut child = std::process::Command::new(program)
        .args(&w[1..])
        .stdin(std::process::Stdio::null())
        .spawn()
        .map_err(|e| format!("{}: {e}", w[0]))?;
    std::thread::spawn(move || child.wait());
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    const GOOD: &str = r#"
v = 1
name = "Casier"
name_fr = "Casier"
icon = "folder"
category = "applications"
keywords = ["files"]
program = "sh"
open = "fili-file --settings"

[[row]]
id = "spare"
kind = "switch"
label = "Open instantly"
get = "fili-file spare status"
set = "fili-file spare %v"

[[row]]
id = "keys"
kind = "select"
label = "Keys"
when = "spare"
get = "fili-term keymap"
set = "fili-term keymap %v"
values = [{ value = "default" }, { value = "mac", label = "Mac" }]

[[row]]
id = "modules"
kind = "list"
label = "Modules"
items = "fili-bar list --json"
set = "fili-bar %v %id"
on = "enable"
off = "disable"
actions = [{ id = "up", label = "↑", run = "fili-bar step %id -1" }]

[[row]]
kind = "note"
warn = true
get = "fili-update channel get --json"
key = "mismatch"
"#;

    #[test]
    fn a_good_manifest() {
        let m = parse("casier", GOOD).unwrap();
        assert_eq!(m.row.len(), 4);
    }

    #[test]
    fn bad_manifests() {
        for (bad, why) in [
            (GOOD.replace("v = 1", "v = 2"), "v:"),
            (GOOD.replace("\"applications\"", "\"apps\""), "category"),
            (GOOD.replace("fili-file spare %v", "fili-file spare"), "needs %v"),
            (GOOD.replace("fili-file spare %v", "fili-file spare %x"), "placeholder"),
            (GOOD.replace("when = \"spare\"", "when = \"nothing\""), "when"),
            (GOOD.replace("id = \"keys\"", "id = \"spare\""), "twice"),
            (GOOD.replace("run = \"fili-bar step %id -1\"", "run = \"fili-bar step -1\""), "needs %id"),
            (GOOD.replace("kind = \"select\"", "kind = \"slider\""), "kind"),
            (GOOD.replace("name_fr", "nom"), "unknown field"),
        ] {
            let p = parse("casier", &bad).expect_err(why);
            assert!(p.iter().any(|p| p.contains(why)), "{why}: {p:?}");
        }
        assert!(parse("Casier", GOOD).is_err());
    }

    #[test]
    fn commands_of_rows() {
        let m = parse("casier", GOOD).unwrap();
        let r = &m.row[0];
        assert_eq!(words(r.set.as_ref().unwrap(), r.on_value(), ""), ["fili-file", "spare", "on"]);
        let l = &m.row[2];
        assert_eq!(words(l.set.as_ref().unwrap(), l.off_value(), "clock"), ["fili-bar", "disable", "clock"]);
        let home = std::env::var("HOME").unwrap_or_default();
        assert_eq!(words("xdg-open ~/.config/x.toml", "", ""), ["xdg-open".to_string(), format!("{home}/.config/x.toml")]);
    }

    #[test]
    fn picks_a_field() {
        let v = json!({"last": {"ok": true}, "frequency": "daily"});
        assert_eq!(pick(&v, "last.ok"), Some(&Value::Bool(true)));
        assert_eq!(pick(&v, "frequency").map(text), Some("daily".into()));
        assert_eq!(pick(&v, "nothing"), None);
    }
}
