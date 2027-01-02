//! Réglages (fili-settings): the settings of Filigrane in one window. It keeps no setting of its own: each pane reads and
//! changes a setting through the command that owns it (src/commands.rs). See `README.md`.

mod bridge;
mod commands;
mod context;
mod ctl;
mod folders;
mod gui;
mod i18n;
mod logs;
mod manifests;
mod panes;
mod screens;
mod theme;
mod window;

use fili_ui as _;

use std::process::ExitCode;

const USAGE: &str = "usage: fili-settings [--pane PANE] [--no-header] [--no-footer]   open the window (on a pane)
       fili-settings get PANE          what a pane shows, as JSON (the pane ids of --pane)
       fili-settings set SETTING VALUE...   change a setting through the command that owns it
       fili-settings ctl [--pid PID] action NAME [ARG] | state | actions
       fili-settings lint FILE.toml...   check panes declared by applications (shell/settings/<id>.toml)";

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    // No command, only flags of the window (--pane NAME, --no-header, --shot FILE…)
    if args.first().is_none_or(|a| a.starts_with("--") && a != "--help" && a != "--version") {
        gui::run();
    }
    let ok = match args.first().map(String::as_str) {
        Some("-V" | "--version") => {
            println!("fili-settings {}", env!("CARGO_PKG_VERSION"));
            true
        }
        Some("-h" | "--help") => {
            println!("{USAGE}");
            true
        }
        Some("ctl") => match ctl::client(&args[1..]) {
            Ok(answer) => {
                println!("{answer}");
                true
            }
            Err(e) => {
                eprintln!("fili-settings ctl: {e}");
                false
            }
        },
        Some("get") if args.len() == 2 => match commands::pane_id(&args[1]).filter(|p| *p != "sync") {
            Some(pane) => {
                println!("{}", commands::read(pane));
                true
            }
            None => return usage(),
        },
        Some("set") if args.len() >= 3 => match commands::command(&args[1], &args[2..].join(" ")) {
            Ok(words) => match commands::run(&words) {
                Ok(()) => true,
                Err(why) => {
                    eprintln!("fili-settings set: {why}");
                    false
                }
            },
            Err(why) => {
                eprintln!("fili-settings set: {why}");
                return ExitCode::from(2);
            }
        },
        // Not in the usage: what the Displays pane runs (src/screens.rs)
        Some("display") => match screens::main(&args[1..]) {
            Ok(()) => true,
            Err(why) => {
                eprintln!("{why}");
                false
            }
        },
        Some("lint") if args.len() >= 2 => args[1..].iter().fold(true, |ok, f| {
            let id = std::path::Path::new(f).file_stem().map(|s| s.to_string_lossy().to_string()).unwrap_or_default();
            match std::fs::read_to_string(f).map_err(|e| vec![e.to_string()]).and_then(|t| manifests::parse(&id, &t)) {
                Ok(_) => ok,
                Err(problems) => {
                    problems.iter().for_each(|p| eprintln!("{f}: {p}"));
                    false
                }
            }
        }),
        _ => return usage(),
    };
    if ok { ExitCode::SUCCESS } else { ExitCode::FAILURE }
}

fn usage() -> ExitCode {
    eprintln!("{USAGE}");
    ExitCode::from(2)
}
