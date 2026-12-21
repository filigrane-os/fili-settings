//! Wallpaper: the images of ~/.local/share/wallpapers (the distribution's) and ~/Pictures/Wallpapers (the user's own);
//! `wallpaper IMAGE` shows one (it stays running as swaybg: started detached through `setsid -f`).

use super::Pane;
use crate::commands::{line, text_arg};
use serde_json::{Value, json};
use std::path::{Path, PathBuf};

pub const PANE: Pane = Pane { id: "wallpaper", needs: &[], settings: &["set-wallpaper"], command, read };

const IMAGES: [&str; 5] = ["png", "jpg", "jpeg", "webp", "avif"];

fn home() -> PathBuf {
    std::env::var_os("HOME").map(PathBuf::from).unwrap_or_default()
}

fn folders() -> [PathBuf; 2] {
    [home().join(".local/share/wallpapers"), home().join("Pictures/Wallpapers")]
}

fn is_image(p: &Path) -> bool {
    p.extension().and_then(|e| e.to_str()).is_some_and(|e| IMAGES.contains(&e.to_ascii_lowercase().as_str()))
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    let p = Path::new(value);
    // Only an image of one of the two folders
    let inside = folders().iter().any(|d| p.parent() == Some(d.as_path()));
    (setting == "set-wallpaper" && text_arg(value) && p.is_absolute() && inside && is_image(p) && !value.contains("/../"))
        .then(|| line(&["setsid", "-f", "wallpaper", value]))
}

fn read() -> Value {
    let [dist, own] = folders();
    let list = |d: &Path| -> Vec<String> {
        let mut v: Vec<String> = std::fs::read_dir(d)
            .map(|r| r.flatten().map(|e| e.path()).filter(|p| is_image(p)).map(|p| p.to_string_lossy().into_owned()).collect())
            .unwrap_or_default();
        v.sort();
        v
    };
    let state = std::env::var_os("XDG_STATE_HOME").map(PathBuf::from).unwrap_or_else(|| home().join(".local/state"));
    let current = std::fs::read_to_string(state.join("wallpaper")).map(|t| t.trim().to_string()).unwrap_or_default();
    json!({ "current": current, "images": list(&dist), "own": list(&own), "own_folder": own.to_string_lossy() })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        let home = std::env::var("HOME").unwrap();
        let ok = format!("{home}/.local/share/wallpapers/filigrane.png");
        assert_eq!(command("set-wallpaper", &ok).unwrap(), ["setsid", "-f", "wallpaper", &ok]);
        for v in [
            "/etc/passwd",
            "filigrane.png",
            &format!("{home}/.local/share/wallpapers/notes.txt"),
            &format!("{home}/Pictures/x.png"),
        ] {
            assert!(command("set-wallpaper", v).is_err(), "{v:?}");
        }
    }
}
