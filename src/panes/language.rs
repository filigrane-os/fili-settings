//! Language: `fili-lang list` / `set CODE`.

use super::Pane;
use crate::commands::{json_of, line, word};
use serde_json::{Value, json};

pub const PANE: Pane = Pane { id: "language", needs: &["fili-lang"], settings: &["set-language"], command, read };

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match (setting, value.split_whitespace().collect::<Vec<_>>().as_slice()) {
        ("set-language", [code]) if word(code) => Some(line(&["fili-lang", "set", code])),
        _ => None,
    }
}

fn read() -> Value {
    json!({ "languages": json_of(&["fili-lang", "list"]) })
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-language", "fr").unwrap(), ["fili-lang", "set", "fr"]);
        assert!(command("set-language", "fr en").is_err());
    }
}
