//! `fili-settings display …`: the changes of the Displays pane that take more than one command. The pane, the bar menu and
//! `fili-settings set` run them through `src/panes/displays.rs`, which checks the values.
//!
//! A change that can leave nothing to see (resolution, rotation, a screen turned off) is taken back after 15 seconds unless
//! it is confirmed. What to run to go back is written to a file of the session before the change, and a program of its own
//! waits for the end of the delay: the screens come back even when the window was closed or died with its screen.
//!
//! Every change that stays is followed by `display-save update`, which only rewrites the layout kept for these screens when
//! there is one.

use crate::commands::{json_of, line, run};
use crate::i18n::tr;
use serde_json::{Value, json};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const DELAY: u64 = 15;

/// The words that run `fili-settings display …`: this program, or the installed one once an update replaced it
pub fn words(args: &[&str]) -> Vec<String> {
    let me = std::env::current_exe().ok().filter(|p| p.is_file()).map(|p| p.display().to_string());
    std::iter::once(me.unwrap_or_else(|| "fili-settings".into())).chain(args_of(args)).collect()
}

fn args_of(args: &[&str]) -> Vec<String> {
    line(&[&["display"], args].concat())
}

pub fn main(args: &[String]) -> Result<(), String> {
    match args.iter().map(String::as_str).collect::<Vec<_>>().as_slice() {
        ["try", output, change @ ..] if !change.is_empty() => attempt(output, change),
        ["on", output] => turn_on(output),
        ["set", output, change @ ..] if !change.is_empty() => niri(output, change).map(|()| follow()),
        ["layout", places @ ..] if !places.is_empty() && places.len() % 3 == 0 => {
            // Each screen that is on gets a position of its own: niri places again the ones without one when another moves
            for p in places.chunks(3) {
                niri(p[0], &["position", "set", p[1], p[2]])?;
            }
            follow();
            Ok(())
        }
        ["reset"] => run(&line(&["display-save", "reset"])).map(|()| follow()),
        ["confirm"] => {
            take(None);
            follow();
            Ok(())
        }
        ["revert"] => take(None).map_or(Ok(()), |p| restore(&p)),
        ["wait", id] => {
            std::thread::sleep(Duration::from_secs(delay()));
            take(Some(id)).map_or(Ok(()), |p| restore(&p))
        }
        _ => {
            Err("usage: fili-settings display try|set OUTPUT CHANGE… | on OUTPUT | layout OUTPUT X Y… | reset | confirm | revert"
                .into())
        }
    }
}

/// A change waiting to be confirmed: the screen and the seconds left; null without one
pub fn pending() -> Value {
    read(&file()).map_or(Value::Null, |p| {
        let left = p["until"].as_u64().unwrap_or(0).saturating_sub(now()).div_ceil(1000);
        json!({ "output": p["output"], "left": left })
    })
}

/// Connectors with a screen plugged that niri has no output for: no graphics pipe is free for them
pub fn undetected(known: &[&str]) -> Vec<String> {
    let dir = std::env::var_os("FILI_SETTINGS_DRM").map_or_else(|| PathBuf::from("/sys/class/drm"), PathBuf::from);
    let mut names: Vec<String> = std::fs::read_dir(dir)
        .into_iter()
        .flatten()
        .flatten()
        .filter(|d| std::fs::read_to_string(d.path().join("status")).is_ok_and(|s| s.trim() == "connected"))
        // card1-DP-3
        .filter_map(|d| d.file_name().to_string_lossy().split_once('-').map(|(_, n)| n.to_string()))
        .filter(|n| !known.contains(&n.as_str()))
        .collect();
    names.sort();
    names
}

fn niri(output: &str, change: &[&str]) -> Result<(), String> {
    run(&line(&[&["niri", "msg", "output", output], change].concat()))
}

fn outputs() -> Value {
    json_of(&["niri", "msg", "-j", "outputs"])
}

/// The layout kept for these screens takes the change, when there is one. niri needs a moment to apply it first.
fn follow() {
    std::thread::sleep(Duration::from_millis(400));
    let _ = run(&line(&["display-save", "update"]));
}

fn attempt(output: &str, change: &[&str]) -> Result<(), String> {
    if read(&file()).is_some() {
        return Err(tr("Another change of the screens waits to be confirmed").into());
    }
    let all = outputs();
    if change == ["off"] && !all.as_object().is_some_and(|o| o.values().any(|s| s["name"] != output && !s["logical"].is_null())) {
        return Err(tr("The last screen that is on cannot be turned off").into());
    }
    let back = back(&all, output).ok_or_else(|| tr("This screen is not connected").to_string())?;
    let id = format!("{}-{}", std::process::id(), now());
    let state = json!({ "id": id, "output": output, "until": now() + delay() * 1000, "back": back });
    std::fs::write(file(), state.to_string()).map_err(|e| format!("{}: {e}", file().display()))?;
    // In a group of its own: it outlives the window
    let waiting = words(&["wait", &id]);
    let started = {
        use std::os::unix::process::CommandExt;
        Command::new(&waiting[0])
            .args(&waiting[1..])
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null())
            .process_group(0)
            .spawn()
    };
    let done = started.map(|_| ()).map_err(|e| e.to_string()).and_then(|()| niri(output, change));
    if done.is_err() {
        take(Some(&id));
    } else {
        // What is read next shows the change
        std::thread::sleep(Duration::from_millis(300));
    }
    done
}

fn turn_on(output: &str) -> Result<(), String> {
    niri(output, &["on"])?;
    std::thread::sleep(Duration::from_secs(1));
    let all = outputs();
    let on = all.as_object().is_some_and(|o| o.values().any(|s| s["name"] == output && !s["logical"].is_null()));
    if !on {
        return Err(tr(
            "This screen stayed off: the graphics card drives a limited number of screens, turn another one off first",
        )
        .into());
    }
    follow();
    Ok(())
}

/// The commands that bring a screen back to what it is now, then every screen to its place
fn back(all: &Value, output: &str) -> Option<Vec<Vec<String>>> {
    let all: Vec<&Value> = all.as_object()?.values().collect();
    let s = all.iter().find(|s| s["name"] == output)?;
    if s["logical"].is_null() {
        return Some(vec![line(&[output, "off"])]);
    }
    let mut out = vec![line(&[output, "on"])];
    if let Some(m) = s["current_mode"].as_u64().and_then(|i| s["modes"].get(i as usize)) {
        let kind = if s["is_custom_mode"] == true { "custom-mode" } else { "mode" };
        out.push(line(&[output, kind, &mode(m)]));
    }
    out.push(line(&[output, "scale", &s["logical"]["scale"].to_string()]));
    out.push(line(&[output, "transform", &transform(s["logical"]["transform"].as_str().unwrap_or("Normal"))]));
    for o in all.iter().filter(|o| !o["logical"].is_null()) {
        let (x, y) = (o["logical"]["x"].to_string(), o["logical"]["y"].to_string());
        out.push(line(&[o["name"].as_str()?, "position", "set", &x, &y]));
    }
    Some(out)
}

/// 2560x1440@59.951, as `niri msg output NAME mode` takes it
pub fn mode(m: &Value) -> String {
    format!("{}x{}@{:.3}", m["width"], m["height"], m["refresh_rate"].as_f64().unwrap_or(0.0) / 1000.0)
}

/// Flipped90 (what niri prints) -> flipped-90 (what it takes)
pub fn transform(t: &str) -> String {
    let t = t.to_lowercase();
    t.strip_prefix("flipped").filter(|r| !r.is_empty()).map(|r| format!("flipped-{r}")).unwrap_or(t)
}

/// Every command runs, even after one that failed: the more comes back, the better. The first failure is told.
fn restore(state: &Value) -> Result<(), String> {
    let mut first = Ok(());
    for c in state["back"].as_array().into_iter().flatten() {
        let words: Vec<&str> = c.as_array().into_iter().flatten().filter_map(Value::as_str).collect();
        if let Some((output, change)) = words.split_first() {
            first = first.and(niri(output, change));
        }
    }
    std::thread::sleep(Duration::from_millis(300));
    first
}

// ---- The change that waits ----------------------------------------------------------------------------------------------

fn delay() -> u64 {
    std::env::var("FILI_SETTINGS_CONFIRM_SECONDS").ok().and_then(|s| s.parse().ok()).unwrap_or(DELAY)
}

fn now() -> u64 {
    SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_millis() as u64)
}

fn file() -> PathBuf {
    let dir = std::env::var_os("FAKE_STATE").or_else(|| std::env::var_os("XDG_RUNTIME_DIR"));
    dir.map_or_else(std::env::temp_dir, PathBuf::from).join("fili-settings-display.json")
}

/// The change that waits; one whose program died long ago no longer counts
fn read(path: &Path) -> Option<Value> {
    let p: Value = serde_json::from_str(&std::fs::read_to_string(path).ok()?).ok()?;
    (p["until"].as_u64()? + 5000 > now()).then_some(p)
}

/// Takes the change that waits (only the one named `id`, when given): whoever takes it is the only one to act on it
fn take(id: Option<&str>) -> Option<Value> {
    let p = read(&file())?;
    if id.is_some_and(|id| p["id"] != id) {
        return None;
    }
    std::fs::remove_file(file()).ok()?;
    Some(p)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn goes_back_to_what_each_screen_was() {
        let all = json!({
            "DP-1": { "name": "DP-1", "current_mode": 1, "modes": [
                { "width": 1920, "height": 1080, "refresh_rate": 60000 }, { "width": 2560, "height": 1440, "refresh_rate": 59951 }],
                "logical": { "x": -2560, "y": 10, "scale": 1.25, "transform": "Flipped90" } },
            "DP-2": { "name": "DP-2", "current_mode": null, "modes": [], "logical": null },
            "eDP-1": { "name": "eDP-1", "current_mode": null, "modes": [],
                "logical": { "x": 0, "y": 0, "scale": 2.0, "transform": "Normal" } },
        });
        let text: Vec<String> = back(&all, "DP-1").unwrap().iter().map(|c| c.join(" ")).collect();
        assert_eq!(
            text,
            [
                "DP-1 on",
                "DP-1 mode 2560x1440@59.951",
                "DP-1 scale 1.25",
                "DP-1 transform flipped-90",
                "DP-1 position set -2560 10",
                "eDP-1 position set 0 0",
            ]
        );
        assert_eq!(back(&all, "DP-2").unwrap(), [["DP-2", "off"]]);
        assert!(back(&all, "HDMI-A-1").is_none());
    }

    #[test]
    fn transforms() {
        assert_eq!(["Normal", "90", "Flipped", "Flipped270"].map(transform), ["normal", "90", "flipped", "flipped-270"]);
    }
}
