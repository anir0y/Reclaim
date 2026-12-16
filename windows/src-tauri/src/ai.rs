use crate::models::{AiProviderInfo, AiRecommendation, SmartCandidate};
use std::path::PathBuf;
use std::process::Command;

fn find_executable(cmd: &str) -> Option<String> {
    #[cfg(target_os = "windows")]
    {
        if let Ok(out) = Command::new("where").arg(cmd).output() {
            if out.status.success() {
                let first = String::from_utf8_lossy(&out.stdout)
                    .lines()
                    .next()
                    .map(|s| s.trim().to_string());
                if first.as_deref().is_some_and(|s| !s.is_empty()) {
                    return first;
                }
            }
        }
        if let Some(home) = dirs::home_dir() {
            let candidates = [
                home.join(".local").join("bin").join(format!("{}.exe", cmd)),
                home.join("AppData")
                    .join("Roaming")
                    .join("npm")
                    .join(format!("{}.cmd", cmd)),
            ];
            for c in candidates {
                if c.exists() {
                    return Some(c.to_string_lossy().to_string());
                }
            }
        }
        None
    }
    #[cfg(not(target_os = "windows"))]
    {
        if let Ok(out) = Command::new("which").arg(cmd).output() {
            if out.status.success() {
                let s = String::from_utf8_lossy(&out.stdout).trim().to_string();
                if !s.is_empty() {
                    return Some(s);
                }
            }
        }
        if let Some(home) = dirs::home_dir() {
            let candidates: Vec<PathBuf> = vec![
                home.join(".local").join("bin").join(cmd),
                PathBuf::from("/opt/homebrew/bin").join(cmd),
                PathBuf::from("/usr/local/bin").join(cmd),
            ];
            for c in candidates {
                if c.exists() {
                    return Some(c.to_string_lossy().to_string());
                }
            }
        }
        None
    }
}

pub fn detect_providers() -> Vec<AiProviderInfo> {
    let specs = [
        ("claude", "Claude CLI", "claude"),
        ("agy", "Agy CLI", "agy"),
        ("codex", "Codex CLI", "codex"),
    ];
    specs
        .iter()
        .map(|(id, name, cmd)| {
            let resolved = find_executable(cmd);
            AiProviderInfo {
                id: (*id).to_string(),
                name: (*name).to_string(),
                command: (*cmd).to_string(),
                available: resolved.is_some(),
                resolved_path: resolved,
            }
        })
        .collect()
}

pub fn build_triage_prompt(candidates: &[SmartCandidate]) -> String {
    let payload: Vec<serde_json::Value> = candidates
        .iter()
        .take(40)
        .map(|c| {
            serde_json::json!({
                "path": c.path,
                "name": c.name,
                "sizeBytes": c.size,
                "isDir": c.is_dir,
                "location": c.location,
                "ruleHint": c.rule_hint,
            })
        })
        .collect();

    format!(
        "You are Reclaim, a cautious disk-cleanup assistant. Classify each item as \"safe\" (installers, caches, temp archives), \"review\" (old downloads/media user should inspect), or \"keep\" (personal docs, configs, projects). Return ONLY a JSON array of objects with keys: path, verdict, reason (<=12 words).\n\nItems:\n{}",
        serde_json::to_string_pretty(&payload).unwrap_or_default()
    )
}

pub fn run_local_ai_triage(
    provider: &str,
    candidates: Vec<SmartCandidate>,
) -> Result<Vec<AiRecommendation>, String> {
    let prompt = build_triage_prompt(&candidates);
    let bin = find_executable(provider)
        .ok_or_else(|| format!("{} CLI not found in PATH", provider))?;

    let output = match provider {
        "claude" | "agy" => Command::new(&bin).args(["-p", &prompt]).output(),
        "codex" => Command::new(&bin).args(["exec", &prompt]).output(),
        _ => return Err(format!("Unsupported local CLI provider: {}", provider)),
    }
    .map_err(|e| format!("Failed to launch {}: {}", provider, e))?;

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr).trim().to_string();
        return Err(if stderr.is_empty() {
            format!("{} exited with status {}", provider, output.status)
        } else {
            stderr
        });
    }

    let raw = String::from_utf8_lossy(&output.stdout);
    extract_json_array(&raw)
        .ok_or_else(|| "Could not parse JSON recommendations from CLI output".to_string())
}

fn extract_json_array(raw: &str) -> Option<Vec<AiRecommendation>> {
    let start = raw.find('[')?;
    let end = raw.rfind(']')?;
    if end <= start {
        return None;
    }
    serde_json::from_str(&raw[start..=end]).ok()
}
