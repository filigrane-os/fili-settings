//! Assistant: `fili-assistant status` (JSON) and `fili-assistant set agent|model|agent-model VALUE`, `set args AGENT
//! OPTIONS`. Installing an agent and signing in open a terminal: they stay in the Settings of the shell and in fili-ai.

use super::Pane;
use crate::commands::{json_of, line, word};
use serde_json::Value;

pub const PANE: Pane = Pane {
    id: "assistant",
    needs: &["fili-assistant"],
    settings: &["set-assistant-agent", "set-assistant-model", "set-assistant-quick-model", "set-assistant-options"],
    command,
    read,
};

/// A model name of an agent (sonnet, gpt-oss:20b), or "default" for the agent's own
fn model(v: &str) -> bool {
    !v.is_empty()
        && v.len() <= 80
        && !v.starts_with('-')
        && v.chars().all(|c| c.is_ascii_alphanumeric() || matches!(c, '.' | '_' | '-' | ':' | '/'))
}

/// Plain options only, as the shell page allows: letters, digits, spaces and . _ : / = ~ , @ + -
fn options(v: &str) -> bool {
    v.len() <= 400 && v.chars().all(|c| c.is_ascii_alphanumeric() || " ._:/=~,@+-".contains(c))
}

fn command(setting: &str, value: &str) -> Option<Vec<String>> {
    match setting {
        "set-assistant-agent" if word(value) => Some(line(&["fili-assistant", "set", "agent", value])),
        "set-assistant-model" if model(value) => {
            Some(line(&["fili-assistant", "set", "model", if value == "default" { "" } else { value }]))
        }
        "set-assistant-quick-model" if model(value) => Some(line(&["fili-assistant", "set", "agent-model", value])),
        "set-assistant-options" => {
            let (agent, opts) = value.split_once(' ').unwrap_or((value, ""));
            (word(agent) && options(opts.trim())).then(|| line(&["fili-assistant", "set", "args", agent, opts.trim()]))
        }
        _ => None,
    }
}

fn read() -> Value {
    json_of(&["fili-assistant", "status"])
}

#[cfg(test)]
mod tests {
    use crate::commands::command;

    #[test]
    fn changes() {
        assert_eq!(command("set-assistant-agent", "codex").unwrap(), ["fili-assistant", "set", "agent", "codex"]);
        assert_eq!(command("set-assistant-model", "default").unwrap(), ["fili-assistant", "set", "model", ""]);
        assert_eq!(
            command("set-assistant-options", "claude --permission-mode plan").unwrap(),
            ["fili-assistant", "set", "args", "claude", "--permission-mode plan"]
        );
        assert_eq!(command("set-assistant-options", "codex").unwrap()[4], "");
        for (s, v) in
            [("set-assistant-model", "--x"), ("set-assistant-options", "claude $(rm -rf ~)"), ("set-assistant-agent", "a b")]
        {
            assert!(command(s, v).is_err(), "{s} {v:?}");
        }
    }
}
