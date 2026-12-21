//! Storage & Sync: a placeholder, nothing to read or change yet (docs/plan-fili-sync.md of the distribution).

use super::Pane;
use serde_json::json;

pub const PANE: Pane = Pane { id: "sync", needs: &[], settings: &[], command: |_, _| None, read: || json!({}) };
