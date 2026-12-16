use crate::models::{HistoryEntry, TrashResult};
use crate::safety::{history_path, is_protected_path, load_settings};
use chrono::Utc;
use std::fs;
use std::path::Path;
use std::process::Command;
use uuid::Uuid;

pub fn load_history() -> Vec<HistoryEntry> {
    let p = history_path();
    fs::read_to_string(p)
        .ok()
        .and_then(|s| serde_json::from_str(&s).ok())
        .unwrap_or_default()
}

pub fn save_history(entries: &[HistoryEntry]) -> Result<(), String> {
    let json = serde_json::to_string_pretty(entries).map_err(|e| e.to_string())?;
    fs::write(history_path(), json).map_err(|e| e.to_string())
}

pub fn move_paths_to_trash(items: Vec<(String, u64)>, source: String) -> TrashResult {
    let settings = load_settings();
    let mut history = load_history();
    let mut created = Vec::new();
    let mut freed_bytes = 0u64;
    let mut errors = Vec::new();
    let now = Utc::now().timestamp();

    for (path_str, size) in items {
        let p = Path::new(&path_str);
        if !p.exists() {
            errors.push(format!("Not found: {}", path_str));
            continue;
        }
        if is_protected_path(p, &settings.never_touch) {
            errors.push(format!("Protected path skipped: {}", path_str));
            continue;
        }

        match trash::delete(p) {
            Ok(()) => {
                let name = p
                    .file_name()
                    .map(|n| n.to_string_lossy().to_string())
                    .unwrap_or_else(|| path_str.clone());
                let entry = HistoryEntry {
                    id: Uuid::new_v4().to_string(),
                    original_path: path_str,
                    name,
                    size,
                    source: source.clone(),
                    removed_at: now,
                    status: "trashed".to_string(),
                };
                freed_bytes = freed_bytes.saturating_add(size);
                created.push(entry);
            }
            Err(e) => {
                errors.push(format!("{}: {}", path_str, e));
            }
        }
    }

    if !created.is_empty() {
        let mut updated = created.clone();
        updated.extend(history.drain(..));
        updated.truncate(500);
        let _ = save_history(&updated);
    }

    TrashResult {
        entries: created,
        freed_bytes,
        errors,
    }
}

pub fn restore_history_entries(ids: Vec<String>) -> Result<Vec<HistoryEntry>, String> {
    let mut history = load_history();
    let target_paths: Vec<String> = history
        .iter()
        .filter(|e| ids.contains(&e.id) && e.status == "trashed")
        .map(|e| e.original_path.clone())
        .collect();

    if target_paths.is_empty() {
        return Ok(history);
    }

    #[cfg(any(target_os = "windows", target_os = "linux"))]
    {
        if let Ok(items) = trash::os_limited::list() {
            let matching: Vec<_> = items
                .into_iter()
                .filter(|item| {
                    let orig = item.original_path().to_string_lossy().to_string();
                    target_paths.iter().any(|tp| tp.eq_ignore_ascii_case(&orig))
                })
                .collect();
            if !matching.is_empty() {
                trash::os_limited::restore_all(matching).map_err(|e| e.to_string())?;
            }
        }
    }

    for entry in &mut history {
        if ids.contains(&entry.id) && entry.status == "trashed" {
            entry.status = "restored".to_string();
        }
    }
    save_history(&history)?;
    Ok(history)
}

pub fn purge_history_entries(ids: Vec<String>) -> Result<Vec<HistoryEntry>, String> {
    let mut history = load_history();
    #[allow(unused_variables)]
    let target_paths: Vec<String> = history
        .iter()
        .filter(|e| ids.contains(&e.id) && e.status == "trashed")
        .map(|e| e.original_path.clone())
        .collect();

    #[cfg(any(target_os = "windows", target_os = "linux"))]
    {
        if let Ok(items) = trash::os_limited::list() {
            let matching: Vec<_> = items
                .into_iter()
                .filter(|item| {
                    let orig = item.original_path().to_string_lossy().to_string();
                    target_paths.iter().any(|tp| tp.eq_ignore_ascii_case(&orig))
                })
                .collect();
            if !matching.is_empty() {
                let _ = trash::os_limited::purge_all(matching);
            }
        }
    }

    for entry in &mut history {
        if ids.contains(&entry.id) {
            entry.status = "purged".to_string();
        }
    }
    save_history(&history)?;
    Ok(history)
}

pub fn clear_history_log() -> Result<Vec<HistoryEntry>, String> {
    let empty: Vec<HistoryEntry> = Vec::new();
    save_history(&empty)?;
    Ok(empty)
}

pub fn reveal_in_file_manager(path: &str) -> Result<(), String> {
    #[cfg(target_os = "windows")]
    {
        Command::new("explorer")
            .arg(format!("/select,{}", path))
            .spawn()
            .map_err(|e| e.to_string())?;
    }
    #[cfg(target_os = "macos")]
    {
        Command::new("open")
            .args(["-R", path])
            .spawn()
            .map_err(|e| e.to_string())?;
    }
    #[cfg(all(not(target_os = "windows"), not(target_os = "macos")))]
    {
        let parent = Path::new(path)
            .parent()
            .unwrap_or_else(|| Path::new(path));
        Command::new("xdg-open")
            .arg(parent)
            .spawn()
            .map_err(|e| e.to_string())?;
    }
    Ok(())
}
