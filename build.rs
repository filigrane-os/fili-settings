// QML interface compiled into the binary (module Fili.Settings, qrc:/qt/qml/Fili/Settings/qml/), Rust objects of src/bridge.rs
use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    // Tokens of the shared kit (Fili.UI), for the test that checks the FiliTheme.* names used in the QML
    if let Ok(p) = std::env::var("DEP_FILI_UI_THEME_QML") {
        println!("cargo::rustc-env=FILI_UI_THEME_QML={p}");
    }
    // Version of the About card: tag or commit of the repository (absent outside a repository)
    if let Ok(o) = std::process::Command::new("git").args(["describe", "--tags", "--always", "--dirty"]).output()
        && o.status.success()
    {
        println!("cargo:rustc-env=FILI_SETTINGS_GIT={}", String::from_utf8_lossy(&o.stdout).trim());
    }
    // Every file of qml/: a new pane is a new file, nothing to add here
    let mut qml: Vec<String> = std::fs::read_dir("qml")
        .expect("qml/")
        .flatten()
        .map(|e| format!("qml/{}", e.file_name().to_string_lossy()))
        .filter(|p| p.ends_with(".qml"))
        .collect();
    qml.sort();
    println!("cargo::rerun-if-changed=qml");
    CxxQtBuilder::new_qml_module(
        QmlModule::new("Fili.Settings").qml_files(&qml).depend("Fili.UI").depend("QtQuick").depend("QtQuick.Controls"),
    )
    // Fonts of the interface travel with the binary: the application looks the same on any distribution
    .qrc_resources([
        "fonts/Jost-Variable.ttf",
        "fonts/JetBrainsMono-Variable.ttf",
        "fonts/FiliIcons.ttf",
        "icons/fili-settings.svg",
        "brand/filigrane-empile-clair.svg",
        "brand/filigrane-empile-sombre.svg",
    ])
    .qt_module("Quick")
    .files(["src/bridge.rs"])
    .build();
}
