//! About this computer: `fili-about` (JSON: host, then sections of name/value rows). Nothing to change.

use super::Pane;
use crate::commands::json_of;
use serde_json::Value;

pub const PANE: Pane = Pane { id: "about", needs: &["fili-about"], settings: &[], command, read };

fn command(_: &str, _: &str) -> Option<Vec<String>> {
    None
}

fn read() -> Value {
    json_of(&["fili-about"])
}
