//! The folders a pane can open in the file manager: the user's own themes, sounds and wallpapers, and the theme file
//! (`theme.toml`, the colour and type tweaks). Each one is created when it does not exist yet (an empty folder, an empty
//! file), so that the file manager or the editor has something to open; nothing is ever written in it.

use std::path::PathBuf;
use std::process::{Command, Stdio};

/// The kinds a pane names, and whether each is a file rather than a folder
pub const KINDS: &[&str] = &["themes", "theme-file", "sounds", "wallpapers"];

fn home() -> PathBuf {
    PathBuf::from(std::env::var_os("HOME").unwrap_or_default())
}

/// ~/.config/filigrane, where fili-theme and the shell keep the files of the user
fn config() -> PathBuf {
    std::env::var_os("XDG_CONFIG_HOME").map(PathBuf::from).unwrap_or_else(|| home().join(".config")).join("filigrane")
}

/// The path of a kind, and whether it is a file
pub fn path(kind: &str) -> Option<(PathBuf, bool)> {
    match kind {
        "themes" => Some((config().join("themes"), false)),
        "theme-file" => Some((config().join("theme.toml"), true)),
        // The shell reads them there (FiliSound.userDir, Pictures/Wallpapers of the wallpaper pane)
        "sounds" => Some((home().join(".config/filigrane/sounds"), false)),
        "wallpapers" => Some((home().join("Pictures/Wallpapers"), false)),
        _ => None,
    }
}

/// Creates the folder or the file of a kind when missing, then opens it (`xdg-open`). A text is why it could not.
pub fn open(kind: &str) -> Result<(), String> {
    let (path, file) = path(kind).ok_or_else(|| format!("unknown folder: {kind} ({})", KINDS.join(", ")))?;
    let made = if file {
        path.parent()
            .map_or(Ok(()), std::fs::create_dir_all)
            .and_then(|_| std::fs::OpenOptions::new().create(true).append(true).open(&path).map(|_| ()))
    } else {
        std::fs::create_dir_all(&path)
    };
    made.map_err(|e| format!("{}: {e}", path.display()))?;
    let mut child = Command::new("xdg-open")
        .arg(&path)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
        .map_err(|e| format!("xdg-open: {e}"))?;
    // Reaped once it is done, never left as a zombie
    std::thread::spawn(move || child.wait());
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn kinds() {
        for k in KINDS {
            assert!(path(k).is_some(), "{k}");
        }
        assert!(path("theme-file").unwrap().1);
        assert!(path("themes").unwrap().0.ends_with("filigrane/themes"));
        assert!(path("../etc").is_none());
        assert!(open("nowhere").is_err());
    }
}
