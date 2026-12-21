//! The window: one per session, drawn by `qml/Main.qml`.

use crate::{context, ctl, logs, theme, window};
use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};

pub fn run() -> ! {
    // One window: a second launch brings the open one to the front. A picture of the window (--shot) is always a new one
    if !std::env::args().any(|a| a == "--shot")
        && let Some(pid) = ctl::windows().first()
        && window::focus_pid(*pid)
    {
        // `fili-settings --pane energy` with a window already open: that window shows the pane
        if let Some(pane) = crate::bridge::pane_arg() {
            let _ = ctl::client(&["--pid".into(), pid.to_string(), "action".into(), "show-pane".into(), pane]);
        }
        std::process::exit(0);
    }
    logs::init("fili-settings", "filigrane-os/fili-settings", env!("CARGO_PKG_VERSION"), theme::incidents_on());
    logs::capture_qt();
    let mut app = QGuiApplication::new();
    QGuiApplication::set_desktop_file_name(&QString::from("fili-settings"));
    let mut engine = QQmlApplicationEngine::new();
    if let Some(mut engine) = engine.as_mut() {
        // Development (`make run`): the QML is read from the source folders instead of the binary
        if let Ok(dir) = std::env::var("FILI_UI_QML") {
            engine.as_mut().add_import_path(&QString::from(&dir));
        }
        match std::env::var("FILI_QML_DIR") {
            Ok(dir) => engine.load(&QUrl::from(&format!("file://{dir}/Main.qml"))),
            Err(_) => engine.load(&QUrl::from("qrc:/qt/qml/Fili/Settings/qml/Main.qml")),
        }
    }
    let code = app.as_mut().map_or(1, |app| app.exec());
    context::clear();
    std::process::exit(code);
}

#[cfg(test)]
mod tests {
    use std::fs;

    fn read(rel: &str) -> String {
        fs::read_to_string(format!("{}/{rel}", env!("CARGO_MANIFEST_DIR"))).unwrap()
    }

    // Every QML file of the window, one text
    fn all_qml() -> String {
        let mut names: Vec<_> = fs::read_dir(format!("{}/qml", env!("CARGO_MANIFEST_DIR")))
            .unwrap()
            .flatten()
            .map(|e| e.file_name().to_string_lossy().into_owned())
            .filter(|n| n.ends_with(".qml"))
            .collect();
        names.sort();
        names.iter().map(|n| read(&format!("qml/{n}"))).collect()
    }

    // Each pane of src/panes/ has its entry in the paneList of Main.qml and the QML file it names, and the other way round
    #[test]
    fn every_pane_has_its_entry_and_its_file() {
        let main = read("qml/Main.qml");
        let entries: Vec<(String, String)> = main
            .match_indices("{ id: \"")
            .filter_map(|(i, _)| {
                let rest = &main[i + 7..];
                let id = rest.split('"').next()?.to_string();
                let line = rest.lines().next()?;
                let file = line.split("file: \"").nth(1)?.split('"').next()?.to_string();
                Some((id, file))
            })
            .collect();
        for pane in crate::commands::ALL {
            let Some((_, file)) = entries.iter().find(|(id, _)| id == pane.id) else {
                panic!("pane {} has no entry in the paneList of Main.qml", pane.id)
            };
            assert!(
                fs::metadata(format!("{}/qml/{file}.qml", env!("CARGO_MANIFEST_DIR"))).is_ok(),
                "qml/{file}.qml of pane {} is missing",
                pane.id
            );
        }
        for (id, _) in &entries {
            assert!(crate::commands::ALL.iter().any(|p| p.id == id), "{id} of Main.qml is not in src/panes/mod.rs");
        }
        assert_eq!(entries.len(), crate::commands::ALL.len());
    }

    // A misspelled token does not fail at run time: the item just stays transparent
    #[test]
    fn every_theme_token_used_in_qml_is_defined() {
        let defined: Vec<String> = fs::read_to_string(env!("FILI_UI_THEME_QML"))
            .unwrap()
            .lines()
            .filter_map(|l| l.trim().strip_prefix("readonly property "))
            .filter_map(|l| Some(l.split(':').next()?.split_whitespace().last()?.to_string()))
            .chain(["alpha".to_string()])
            .collect();
        let text = all_qml();
        for (i, _) in text.match_indices("FiliTheme.") {
            let name: String = text[i + 10..].chars().take_while(|c| c.is_alphanumeric() || *c == '_').collect();
            assert!(defined.contains(&name), "FiliTheme.{name} is not defined");
        }
    }

    // A function the QML calls but that is not exposed is a run-time TypeError that no other test sees
    #[test]
    fn every_function_called_by_the_qml_is_exposed() {
        let bridge = read("src/bridge.rs");
        let qml = all_qml();
        for object in ["Fili.", "panes."] {
            for (i, _) in qml.match_indices(object) {
                let name: String = qml[i + object.len()..].chars().take_while(|c| c.is_alphanumeric()).collect();
                if !qml[i + object.len() + name.len()..].starts_with('(') {
                    continue;
                }
                let snake: String = name
                    .chars()
                    .flat_map(|c| if c.is_uppercase() { vec!['_', c.to_ascii_lowercase()] } else { vec![c] })
                    .collect();
                assert!(bridge.contains(&format!("fn {snake}(")), "{object}{name}() is called but not in the bridge");
            }
        }
    }
}
