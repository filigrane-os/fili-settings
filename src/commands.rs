//! The commands behind the panes. Réglages keeps no setting of its own: each pane reads what the command that owns a
//! setting prints (`read`), and each change runs that command (`command`). Nothing else writes a file.
//!
//! A change is named by a setting and a value (`set-theme filigrane`), checked here before anything runs: the window, the
//! bar menu and `fili-settings ctl` all go through `command`, so a value that the window could not choose cannot be run.
//!
//! Each pane is a module of `src/panes/` (its settings, the command of each, what it reads); this file only finds the pane
//! of a name or of a setting and runs programs.

use serde_json::Value;
use std::fs::{File, OpenOptions};
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicU32, Ordering};

pub use crate::panes::ALL;

/// The id of a pane named on the command line or by ctl. The ids are the page ids of the Settings window of the shell;
/// `power` and `display` are the names there of the panes Energy and Displays, `files` and `term` of the panes Casier and
/// Aéroport declare (shell/settings/casier.toml, aeroport.toml).
pub fn pane_id(name: &str) -> Option<&'static str> {
    let name = match name {
        "power" => "energy",
        "display" => "displays",
        "files" => "casier",
        "term" => "aeroport",
        _ => name,
    };
    crate::manifests::get(name).map(|m| m.id.as_str()).or_else(|| ALL.iter().map(|p| p.id).find(|p| *p == name))
}

/// The pane that shows a setting
pub fn pane_of(setting: &str) -> Option<&'static str> {
    if setting.starts_with("set:") {
        return crate::manifests::pane_of(setting);
    }
    ALL.iter().find(|p| p.settings.contains(&setting)).map(|p| p.id)
}

/// The command a change runs: program and arguments, never through a shell. An error says what is wrong with the value.
pub fn command(setting: &str, value: &str) -> Result<Vec<String>, String> {
    if setting.starts_with("set:") {
        let words = crate::manifests::command(setting, value.trim()).ok_or_else(|| format!("unknown setting: {setting}"))?;
        return words.ok_or_else(|| format!("{setting}: invalid value {value:?}"));
    }
    let pane = ALL.iter().find(|p| p.settings.contains(&setting)).ok_or_else(|| format!("unknown setting: {setting}"))?;
    (pane.command)(setting, value.trim()).ok_or_else(|| format!("{setting}: invalid value {value:?}"))
}

/// What a pane shows, as JSON. A value the command could not give is null: the pane says it is unavailable. A command
/// that is not installed is listed in `missing` (when the value is an object), so that `get` tells it too.
pub fn read(pane: &str) -> Value {
    let (mut value, missing) = read_checked(pane);
    if let (Value::Object(o), false) = (&mut value, missing.is_empty()) {
        o.insert("missing".into(), Value::from(missing));
    }
    value
}

/// What a pane shows, and the commands it needed that are not installed: the window says so instead of blaming what the
/// command reads (a missing `fili-sound` is not a sound server that does not answer).
pub fn read_checked(pane: &str) -> (Value, Vec<String>) {
    MISSING.with(|m| m.borrow_mut().clear());
    // A manifest named like a pane of the window takes its place
    let value = match crate::manifests::get(pane) {
        Some(m) => crate::manifests::read(m),
        None => ALL.iter().find(|p| p.id == pane).map_or(Value::Object(Default::default()), |p| (p.read)()),
    };
    (value, MISSING.with(|m| std::mem::take(&mut *m.borrow_mut())))
}

/// Whether a missing command leaves the pane with nothing to show (one of its `needs`)
pub fn blocking(pane: &str, missing: &[String]) -> bool {
    crate::manifests::get(pane).is_none()
        && ALL.iter().find(|p| p.id == pane).is_some_and(|p| missing.iter().any(|m| p.needs.contains(&m.as_str())))
}

thread_local! {
    /// The commands a read needed and did not find, in the order they were asked for
    static MISSING: std::cell::RefCell<Vec<String>> = const { std::cell::RefCell::new(Vec::new()) };
}

// ---- Checks of values, shared by the panes ----------------------------------------------------------------------------

/// A word made of the characters a theme, accent, language or channel name can have
pub fn word(v: &str) -> bool {
    !v.is_empty() && v.len() <= 64 && v.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '_' | '.' | '@'))
}

pub fn seconds(v: &str) -> bool {
    !v.is_empty() && v.len() <= 7 && v.chars().all(|c| c.is_ascii_digit())
}

/// A path or a free text handed as one argument: no control character, not empty, not an option
pub fn text_arg(v: &str) -> bool {
    !v.is_empty() && v.len() <= 4096 && !v.starts_with('-') && !v.chars().any(char::is_control)
}

/// The id of an application (an app-id of niri, a .desktop file name): letters, digits and `. _ - + :`, not an option
pub fn ident(v: &str) -> bool {
    !v.is_empty()
        && v.len() <= 200
        && !v.starts_with('-')
        && v.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '_' | '-' | '+' | ':'))
}

/// on or off
pub fn on_off(v: &str) -> bool {
    matches!(v, "on" | "off")
}

/// The fields of a value made of several free texts, separated by tabs (a name and a command, an app and a display)
pub fn fields(v: &str) -> Vec<&str> {
    v.split('\t').map(str::trim).collect()
}

/// The words of a command line, the way `line(&["a", "b"])` writes them
pub fn line(words: &[&str]) -> Vec<String> {
    words.iter().map(|w| w.to_string()).collect()
}

// ---- Programs -----------------------------------------------------------------------------------------------------------

/// A program of the session: on PATH, else in ~/.local/bin (the scripts of the distribution, when the window was started
/// by something that has no ~/.local/bin on its PATH)
pub fn find(program: &str) -> Option<PathBuf> {
    let home = std::env::var_os("HOME").map(|h| Path::new(&h).join(".local/bin"));
    std::env::var_os("PATH")
        .map(|p| std::env::split_paths(&p).collect::<Vec<_>>())
        .unwrap_or_default()
        .into_iter()
        .chain(home)
        .map(|d| d.join(program))
        .find(|p| p.is_file())
}

/// What a command printed, trimmed, when it succeeded
pub fn output(words: &[&str]) -> Option<String> {
    let Some(program) = find(words[0]) else {
        MISSING.with(|m| {
            let mut m = m.borrow_mut();
            if !m.iter().any(|p| p == words[0]) {
                m.push(words[0].to_string());
            }
        });
        return None;
    };
    let out = Command::new(program).args(&words[1..]).stdin(Stdio::null()).stderr(Stdio::null()).output().ok()?;
    out.status.success().then(|| String::from_utf8_lossy(&out.stdout).trim().to_string())
}

pub fn json_of(words: &[&str]) -> Value {
    output(words).and_then(|t| serde_json::from_str(&t).ok()).unwrap_or(Value::Null)
}

pub fn text_of(words: &[&str]) -> Value {
    output(words).filter(|t| !t.is_empty()).map(Value::from).unwrap_or(Value::Null)
}

/// The non-empty lines a command printed, as a JSON list (null when it failed)
pub fn lines_of(words: &[&str]) -> Value {
    output(words)
        .map(|t| Value::from(t.lines().map(str::trim).filter(|l| !l.is_empty()).collect::<Vec<_>>()))
        .unwrap_or(Value::Null)
}

/// Runs a change and waits for it (a password window may be open meanwhile). Err: the reason it did not happen, the last
/// line the command wrote on its error output.
pub fn run(words: &[String]) -> Result<(), String> {
    let program = find(&words[0]).ok_or_else(|| format!("{} is not installed", words[0]))?;
    log::info!("run: {}", words.join(" "));
    // Not pipes: a command that leaves a program running (`setsid -f wallpaper` and its swaybg) hands it its outputs,
    // and reading a pipe to its end would wait as long as that program runs. The errors go to a file, already unlinked.
    let (mut errors, stderr) = error_file().map_err(|e| format!("{}: {e}", words[0]))?;
    let status = Command::new(program)
        .args(&words[1..])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(stderr)
        .status()
        .map_err(|e| format!("{}: {e}", words[0]))?;
    if status.success() {
        return Ok(());
    }
    let mut bytes = Vec::new();
    errors.seek(SeekFrom::Start(0)).and_then(|_| errors.read_to_end(&mut bytes)).map_err(|e| format!("{}: {e}", words[0]))?;
    let err = String::from_utf8_lossy(&bytes);
    let line = err.lines().rev().find(|l| !l.trim().is_empty()).unwrap_or("").trim().to_string();
    let why = line.split_once(": ").map_or(line.clone(), |(_, why)| why.to_string());
    Err(if why.is_empty() { format!("{} failed", words.join(" ")) } else { why })
}

/// A file without a name for the errors of a command: the handle that reads it, and the one the command writes to
fn error_file() -> std::io::Result<(File, File)> {
    static COUNT: AtomicU32 = AtomicU32::new(0);
    let dir = std::env::var_os("XDG_RUNTIME_DIR").map_or_else(std::env::temp_dir, PathBuf::from);
    let path = dir.join(format!("fili-settings-{}-{}", std::process::id(), COUNT.fetch_add(1, Ordering::Relaxed)));
    let file = OpenOptions::new().read(true).append(true).create_new(true).open(&path)?;
    std::fs::remove_file(&path)?;
    let writer = file.try_clone()?;
    Ok((file, writer))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_change_does_not_wait_for_what_it_leaves_running() {
        let start = std::time::Instant::now();
        run(&line(&["sh", "-c", "sleep 20 & exit 0"])).unwrap();
        let why = run(&line(&["sh", "-c", "sleep 20 & echo 'sh: no such image' >&2; exit 1"])).unwrap_err();
        assert_eq!(why, "no such image");
        assert!(start.elapsed() < std::time::Duration::from_secs(10));
    }

    #[test]
    fn every_setting_belongs_to_one_pane() {
        let mut seen = std::collections::HashSet::new();
        for p in ALL {
            for s in p.settings {
                assert!(seen.insert(*s), "{s} is in two panes");
                assert!(s.starts_with("set-"), "{s}");
            }
        }
        assert_eq!(pane_id("power"), Some("energy"));
        assert_eq!(pane_id("display"), Some("displays"));
        assert_eq!(pane_id("nothing"), None);
        assert_eq!(command("set-volume-of-the-moon", "3").unwrap_err(), "unknown setting: set-volume-of-the-moon");
    }

    #[test]
    fn a_missing_command_is_named_not_blamed_on_what_it_reads() {
        assert!(output(&["fili-settings-no-such-command", "status"]).is_none());
        assert!(output(&["fili-settings-no-such-command", "list"]).is_none());
        let missing = MISSING.with(|m| std::mem::take(&mut *m.borrow_mut()));
        assert_eq!(missing, ["fili-settings-no-such-command"]);
        assert!(blocking("sound", &["fili-sound".into()]));
        assert!(!blocking("energy", &["fili-power-profile".into()]), "Energy still shows its delays");
        assert!(!blocking("sound", &[]));
    }

    #[test]
    fn a_free_text_is_one_safe_argument() {
        assert!(text_arg("/home/a/Pictures/my wallpaper.jpg"));
        assert!(!text_arg("--force"));
        assert!(!text_arg("a\nb"));
        assert!(!text_arg(""));
    }
}
