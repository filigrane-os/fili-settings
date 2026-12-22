// Objects exposed to QML (module Fili.Settings): Fili, the environment (live theme, translations, window management, as in
// every fili-* application), and Panes, which reads what the panes show and runs the changes (src/commands.rs).
#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qml_singleton]
        #[qproperty(bool, light, READ, NOTIFY = theme_changed)]
        #[qproperty(QString, accent, READ, NOTIFY = theme_changed)]
        // Counts the changes of the settings files (fili-settings.toml, theme.toml): bindings that read it, and the
        // headless header (Main.qml, onThemeChanged), follow a change made while the window is open
        #[qproperty(i32, settings_rev, cxx_name = "settingsRev", READ, NOTIFY = theme_changed)]
        #[qproperty(bool, key_nav, cxx_name = "keyNav")]
        type Fili = super::FiliRust;

        #[qsignal]
        #[cxx_name = "themeChanged"]
        fn theme_changed(self: Pin<&mut Fili>);
        // Command of `fili-settings ctl` (the menu of the fili-bar, the assistant): number to reply with, verb, argument
        #[qsignal]
        fn command(self: Pin<&mut Fili>, id: i32, verb: &QString, arg: &QString);
        // Answer to a command (see Main.qml, onCommand)
        #[qinvokable]
        fn reply(self: &Fili, id: i32, answer: &QString);

        #[qinvokable]
        #[cxx_name = "themeJson"]
        fn theme_json(self: &Fili) -> QString;
        #[qinvokable]
        fn tr(self: &Fili, text: &QString) -> QString;
        #[qinvokable]
        #[cxx_name = "windowControl"]
        fn window_control(self: &Fili) -> bool;
        #[qinvokable]
        #[cxx_name = "windowState"]
        fn window_state(self: &Fili) -> QString;
        #[qinvokable]
        fn header(self: &Fili) -> bool;
        #[qinvokable]
        fn footer(self: &Fili) -> bool;
        #[qinvokable]
        fn attention(self: &Fili) -> bool;
        #[qinvokable]
        #[cxx_name = "windowButtons"]
        fn window_buttons(self: &Fili) -> bool;
        #[qinvokable]
        #[cxx_name = "setWindowButtons"]
        fn set_window_buttons(self: &Fili, on: bool);
        #[qinvokable]
        #[cxx_name = "windowAction"]
        fn window_action(self: &Fili, name: &QString) -> bool;
        // Small interface state kept between two launches, value as text, empty when absent
        #[qinvokable]
        #[cxx_name = "uiState"]
        fn ui_state(self: &Fili, key: &QString) -> QString;
        #[qinvokable]
        #[cxx_name = "setUiState"]
        fn set_ui_state(self: &Fili, key: &QString, value: &QString);
        // About card: rows [[label, value]] as JSON
        #[qinvokable]
        #[cxx_name = "aboutRows"]
        fn about_rows(self: &Fili) -> QString;
        #[qinvokable]
        #[cxx_name = "copyText"]
        fn copy_text(self: &Fili, text: &QString);
        // Debug panel (src/logs.rs): the log entries after number `since` as JSON {"seq": last number, "entries": [[level,
        // text], ...]} (level 0 debug, 1 info, 2 warning, 3 error), the file of the log, a way to empty the panel, the file
        // opened by its application, and "Ask Lia": records an incident and asks Lia to look at it (its id, "" on failure)
        #[qinvokable]
        fn logs(self: &Fili, since: i32) -> QString;
        #[qinvokable]
        #[cxx_name = "logFile"]
        fn log_file(self: &Fili) -> QString;
        #[qinvokable]
        #[cxx_name = "clearLogs"]
        fn clear_logs(self: &Fili);
        #[qinvokable]
        #[cxx_name = "openPath"]
        fn open_path(self: &Fili, path: &QString);
        // The folders of the user's themes, sounds, wallpapers and the theme file (src/folders.rs): "" once opened, else why
        #[qinvokable]
        #[cxx_name = "openFolder"]
        fn open_folder(self: &Fili, kind: &QString) -> QString;
        // "Ask Lia" header button: `fili-ai here` shows the small field of Lia scoped to this application; the button
        // shows only where the assistant (`fili-ai-daemon`) is installed
        #[qinvokable]
        #[cxx_name = "askLia"]
        fn ask_lia(self: &Fili);
        #[qinvokable]
        #[cxx_name = "liaAvailable"]
        fn lia_available(self: &Fili) -> bool;
        #[qinvokable]
        #[cxx_name = "reportProblem"]
        fn report_problem(self: &Fili, text: &QString) -> QString;
        // The pane asked on the command line (`--pane energy`), empty for the grid
        #[qinvokable]
        #[cxx_name = "startPane"]
        fn start_pane(self: &Fili) -> QString;
        // The panes declared by applications (shell/settings/*.toml), as JSON for the grid and ManifestPane.qml
        #[qinvokable]
        fn manifests(self: &Fili) -> QString;
        // Opens what a declared pane does not show (its `open`): "" when it started, else why not
        #[qinvokable]
        #[cxx_name = "openManifest"]
        fn open_manifest(self: &Fili, id: &QString) -> QString;
    }

    extern "RustQt" {
        #[qobject]
        #[qml_element]
        // What each pane shows, as JSON {pane: values}: src/commands.rs, read(). A pane not read yet is absent
        #[qproperty(QString, values, READ, NOTIFY = changed)]
        // A change is running (a password window may be open meanwhile)
        #[qproperty(bool, busy, READ, NOTIFY = changed)]
        // Why the last change did not happen, empty when it did
        #[qproperty(QString, problem, READ, NOTIFY = changed)]
        // The last change that happened, as "setting value", for the footer
        #[qproperty(QString, done, READ, NOTIFY = changed)]
        type Panes = super::PanesRust;

        #[qsignal]
        fn changed(self: Pin<&mut Panes>);

        // Reads a pane again, out of the interface thread
        #[qinvokable]
        fn load(self: Pin<&mut Panes>, pane: &QString);
        // Runs a change (`set-theme`, "contraste"): "" when it started, else why it cannot (unknown setting, bad value,
        // another change running). The pane is read again when it ends.
        #[qinvokable]
        fn change(self: Pin<&mut Panes>, setting: &QString, value: &QString) -> QString;
        #[qinvokable]
        #[cxx_name = "publishContext"]
        fn publish_context(self: &Panes, state: &QString);
    }

    impl cxx_qt::Initialize for Fili {}
    impl cxx_qt::Threading for Fili {}
    impl cxx_qt::Threading for Panes {}
}

use std::{path::PathBuf, pin::Pin};

use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;

use crate::{commands, context, i18n, theme, window};

fn home() -> String {
    std::env::var("HOME").unwrap_or_default()
}

fn state_dir() -> PathBuf {
    PathBuf::from(std::env::var("XDG_STATE_HOME").unwrap_or_else(|_| format!("{}/.local/state", home()))).join("filigrane")
}

fn ui_file() -> PathBuf {
    state_dir().join("fili-settings-ui")
}

// `key=value` lines: reading of a key
fn ui_get(text: &str, key: &str) -> String {
    text.lines().find_map(|l| l.split_once('=').filter(|(k, _)| *k == key).map(|(_, v)| v.trim().to_string())).unwrap_or_default()
}

// The same text with the key set (or removed when the value is empty)
fn ui_set(text: &str, key: &str, value: &str) -> String {
    let clean = |s: &str| s.replace(['\n', '\r'], " ");
    let (key, value) = (clean(key).replace('=', "-"), clean(value));
    let mut lines: Vec<String> =
        text.lines().filter(|l| l.split_once('=').is_none_or(|(k, _)| k != key)).map(String::from).collect();
    if !value.trim().is_empty() {
        lines.push(format!("{key}={}", value.trim()));
    }
    lines.sort();
    if lines.is_empty() { String::new() } else { lines.join("\n") + "\n" }
}

fn ui_store(key: &str, value: &str) {
    let path = ui_file();
    let text = ui_set(&std::fs::read_to_string(&path).unwrap_or_default(), key, value);
    if let Some(dir) = path.parent() {
        let _ = std::fs::create_dir_all(dir);
    }
    let _ = std::fs::write(path, text);
}

// State of fili-theme ("light" or "dark"), like FiliTheme.qml of the fili-shell
fn read_light() -> bool {
    std::fs::read_to_string(state_dir().join("theme")).map(|t| t.trim() == "light").unwrap_or(false)
}

fn read_accent() -> String {
    std::fs::read_to_string(state_dir().join("accent")).map(|t| t.trim().to_string()).unwrap_or_else(|_| "default".into())
}

pub fn args() -> Vec<String> {
    std::env::args().skip(1).collect()
}

/// The pane asked with `--pane NAME`, when it is one
pub fn pane_arg() -> Option<String> {
    let args = args();
    let at = args.iter().position(|a| a == "--pane")?;
    commands::pane_id(args.get(at + 1)?).map(str::to_string)
}

/// Waits for changes in a directory (inotify, blocked on read: nothing wakes up while nothing changes) and calls `then`
/// until it returns false.
fn watch_dir(dir: PathBuf, then: impl Fn() -> bool + Send + 'static) {
    std::thread::spawn(move || {
        let _ = std::fs::create_dir_all(&dir);
        let Ok(c) = std::ffi::CString::new(dir.as_os_str().as_encoded_bytes()) else { return };
        let fd = unsafe { libc::inotify_init1(libc::IN_CLOEXEC) };
        if fd < 0
            || unsafe { libc::inotify_add_watch(fd, c.as_ptr(), libc::IN_CLOSE_WRITE | libc::IN_MOVED_TO | libc::IN_CREATE) } < 0
        {
            return;
        }
        let mut buf = [0u8; 4096];
        loop {
            if unsafe { libc::read(fd, buf.as_mut_ptr().cast(), buf.len()) } <= 0 || !then() {
                return;
            }
        }
    });
}

#[derive(Default)]
pub struct FiliRust {
    light: bool,
    accent: QString,
    settings_rev: i32,
    key_nav: bool,
}

impl cxx_qt::Initialize for qobject::Fili {
    fn initialize(mut self: Pin<&mut Self>) {
        self.as_mut().rust_mut().light = read_light();
        self.as_mut().rust_mut().accent = QString::from(&read_accent());
        // The settings directory (fili-settings.toml, theme.toml written by `fili-theme font|header` or by hand)
        let qt = self.qt_thread();
        if let Some(dir) = theme::path().parent() {
            watch_dir(dir.to_path_buf(), move || {
                qt.queue(|mut f| {
                    let rev = f.settings_rev.wrapping_add(1);
                    f.as_mut().rust_mut().settings_rev = rev;
                    f.as_mut().theme_changed();
                })
                .is_ok()
            });
        }
        // The state directory (light or dark, accent)
        let qt = self.qt_thread();
        watch_dir(state_dir(), move || {
            let (light, accent) = (read_light(), read_accent());
            qt.queue(move |mut f| {
                if f.light != light || f.accent.to_string() != accent {
                    f.as_mut().rust_mut().light = light;
                    f.as_mut().rust_mut().accent = QString::from(&accent);
                    f.as_mut().theme_changed();
                }
            })
            .is_ok()
        });
        // Commands from `fili-settings ctl`
        let qt = self.qt_thread();
        crate::ctl::serve(move |id, verb, arg| {
            let _ = qt.queue(move |mut f| f.as_mut().command(id, &QString::from(&verb), &QString::from(&arg)));
        });
    }
}

impl qobject::Fili {
    pub fn reply(&self, id: i32, answer: &QString) {
        crate::ctl::reply(id, &answer.to_string());
    }

    pub fn theme_json(&self) -> QString {
        QString::from(&theme::theme_json())
    }

    pub fn tr(&self, text: &QString) -> QString {
        QString::from(i18n::tr(&text.to_string()))
    }

    pub fn window_control(&self) -> bool {
        window::available()
    }

    pub fn window_state(&self) -> QString {
        QString::from(&window::state())
    }

    // Header of the window (toolbar): false = headless (settings and --no-header)
    pub fn header(&self) -> bool {
        theme::window_part("header", &args())
    }

    // Header and footer take the accent colour while the app needs the user (settings, --attention / --no-attention)
    pub fn attention(&self) -> bool {
        theme::window_part("attention", &args())
    }

    // Footer (status bar): false = hidden until it has something to say (settings and --no-footer)
    pub fn footer(&self) -> bool {
        theme::window_part("footer", &args())
    }

    pub fn window_buttons(&self) -> bool {
        ui_get(&std::fs::read_to_string(ui_file()).unwrap_or_default(), "window_buttons") != "0"
    }

    pub fn set_window_buttons(&self, on: bool) {
        ui_store("window_buttons", if on { "1" } else { "0" });
    }

    pub fn window_action(&self, name: &QString) -> bool {
        window::run(&name.to_string())
    }

    pub fn ui_state(&self, key: &QString) -> QString {
        QString::from(&ui_get(&std::fs::read_to_string(ui_file()).unwrap_or_default(), &key.to_string()))
    }

    pub fn set_ui_state(&self, key: &QString, value: &QString) {
        ui_store(&key.to_string(), &value.to_string());
    }

    pub fn about_rows(&self) -> QString {
        let version =
            option_env!("FILI_SETTINGS_GIT").map(str::to_string).unwrap_or_else(|| env!("CARGO_PKG_VERSION").to_string());
        let rows = serde_json::json!([
            [i18n::tr("Also known as"), "fili-settings"],
            [i18n::tr("Part of"), "Filigrane"],
            [i18n::tr("Version"), version],
            [i18n::tr("Settings kept by"), i18n::tr("the commands of the system")],
        ]);
        QString::from(&rows.to_string())
    }

    pub fn logs(&self, since: i32) -> QString {
        let (seq, entries) = crate::logs::since(since.max(0) as u64);
        QString::from(&serde_json::json!({ "seq": seq, "entries": entries }).to_string())
    }

    pub fn log_file(&self) -> QString {
        QString::from(&crate::logs::path().display().to_string())
    }

    pub fn clear_logs(&self) {
        crate::logs::clear();
    }

    pub fn open_path(&self, path: &QString) {
        let _ = std::process::Command::new("xdg-open")
            .arg(path.to_string())
            .stdin(std::process::Stdio::null())
            .stdout(std::process::Stdio::null())
            .stderr(std::process::Stdio::null())
            .spawn();
    }

    pub fn open_folder(&self, kind: &QString) -> QString {
        QString::from(&crate::folders::open(&kind.to_string()).err().unwrap_or_default())
    }

    pub fn ask_lia(&self) {
        let child = std::process::Command::new("fili-ai")
            .arg("here")
            .stdin(std::process::Stdio::null())
            .stdout(std::process::Stdio::null())
            .stderr(std::process::Stdio::null())
            .spawn();
        if let Ok(mut child) = child {
            std::thread::spawn(move || child.wait());
        }
    }

    pub fn lia_available(&self) -> bool {
        std::env::var_os("PATH").is_some_and(|p| std::env::split_paths(&p).any(|d| d.join("fili-ai-daemon").is_file()))
    }

    pub fn report_problem(&self, text: &QString) -> QString {
        let said = text.to_string();
        let message = if said.trim().is_empty() { "Problem reported from the Debug panel".to_string() } else { said };
        QString::from(&crate::logs::incident("manual", &message, true).unwrap_or_default())
    }

    pub fn start_pane(&self) -> QString {
        QString::from(&pane_arg().unwrap_or_default())
    }

    pub fn manifests(&self) -> QString {
        QString::from(&crate::manifests::for_window(i18n::language() == "fr").to_string())
    }

    pub fn open_manifest(&self, id: &QString) -> QString {
        QString::from(&crate::manifests::open(&id.to_string()).err().unwrap_or_default())
    }

    pub fn copy_text(&self, text: &QString) {
        use std::io::Write;
        if let Ok(mut c) = std::process::Command::new("wl-copy")
            .stdin(std::process::Stdio::piped())
            .stdout(std::process::Stdio::null())
            .stderr(std::process::Stdio::null())
            .spawn()
            && let Some(mut stdin) = c.stdin.take()
        {
            let _ = stdin.write_all(text.to_string().as_bytes());
        }
    }
}

#[derive(Default)]
pub struct PanesRust {
    values: QString,
    busy: bool,
    problem: QString,
    done: QString,
}

/// The values of every pane read so far, with this pane's new ones. `_missing` has, for each pane, the commands it needed
/// that are not installed and whether the pane has nothing to show without them.
fn merged(values: &QString, pane: &str, (read, missing): (serde_json::Value, Vec<String>)) -> QString {
    let mut all: serde_json::Value = serde_json::from_str(&values.to_string()).unwrap_or_else(|_| serde_json::json!({}));
    all["_missing"][pane] = if missing.is_empty() {
        serde_json::Value::Null
    } else {
        serde_json::json!({ "programs": missing, "blocking": commands::blocking(pane, &missing) })
    };
    all[pane] = read;
    QString::from(&all.to_string())
}

impl qobject::Panes {
    pub fn load(self: Pin<&mut Self>, pane: &QString) {
        let Some(pane) = commands::pane_id(&pane.to_string()) else { return };
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let read = commands::read_checked(pane);
            let _ = qt.queue(move |mut p| {
                let values = merged(&p.values, pane, read);
                p.as_mut().rust_mut().values = values;
                p.changed();
            });
        });
    }

    pub fn change(mut self: Pin<&mut Self>, setting: &QString, value: &QString) -> QString {
        let (setting, value) = (setting.to_string(), value.to_string());
        if self.busy {
            return QString::from(i18n::tr("Another change is running"));
        }
        let words = match commands::command(&setting, &value) {
            Ok(words) => words,
            Err(why) => return QString::from(&why),
        };
        let pane = commands::pane_of(&setting).unwrap_or_default();
        {
            let mut state = self.as_mut().rust_mut();
            state.busy = true;
            state.problem = QString::default();
        }
        self.as_mut().changed();
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let outcome = commands::run(&words);
            let read = commands::read_checked(pane);
            let _ = qt.queue(move |mut p| {
                let values = merged(&p.values, pane, read);
                let mut state = p.as_mut().rust_mut();
                state.busy = false;
                state.values = values;
                match outcome {
                    Ok(()) => state.done = QString::from(&format!("{setting} {value}")),
                    Err(why) => {
                        log::warn!("{setting} {value}: {why}");
                        state.problem = QString::from(&why);
                    }
                }
                p.changed();
            });
        });
        QString::default()
    }

    pub fn publish_context(&self, state: &QString) {
        context::publish(&state.to_string());
    }
}
