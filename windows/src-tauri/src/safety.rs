use crate::models::AppSettings;
use std::fs;
use std::path::{Path, PathBuf};

pub fn support_dir() -> PathBuf {
    let base = dirs::config_dir()
        .or_else(dirs::home_dir)
        .unwrap_or_else(|| PathBuf::from("."));
    let dir = base.join("Reclaim");
    let _ = fs::create_dir_all(&dir);
    dir
}

pub fn settings_path() -> PathBuf {
    support_dir().join("settings.json")
}

pub fn history_path() -> PathBuf {
    support_dir().join("history.json")
}

pub fn load_settings() -> AppSettings {
    let p = settings_path();
    fs::read_to_string(p)
        .ok()
        .and_then(|s| serde_json::from_str(&s).ok())
        .unwrap_or_default()
}

pub fn save_settings(settings: &AppSettings) -> Result<(), String> {
    let json = serde_json::to_string_pretty(settings).map_err(|e| e.to_string())?;
    fs::write(settings_path(), json).map_err(|e| e.to_string())
}

pub fn home_dir() -> PathBuf {
    dirs::home_dir().unwrap_or_else(|| PathBuf::from("."))
}

/// Core protected paths that Reclaim refuses to delete outright.
pub fn is_protected_path(path: &Path, never_touch: &[String]) -> bool {
    let norm = normalize(path);

    // User Never Touch exclusions
    for ex in never_touch {
        let ex_norm = normalize(Path::new(ex));
        if norm == ex_norm || norm.starts_with(&format!("{}{}", ex_norm, std::path::MAIN_SEPARATOR)) {
            return true;
        }
    }

    // Root or home folder itself
    if path.parent().is_none() {
        return true;
    }
    let home = home_dir();
    let home_norm = normalize(&home);
    if norm == home_norm {
        return true;
    }

    // Key top-level user directories
    let protected_home_children = [
        "Documents",
        "Desktop",
        "Pictures",
        "Music",
        "Videos",
        "OneDrive",
        "AppData",
        "Library",
        ".ssh",
        ".gnupg",
    ];
    for child in protected_home_children {
        let candidate = normalize(&home.join(child));
        if norm == candidate {
            return true;
        }
    }

    // Windows system roots
    #[cfg(target_os = "windows")]
    {
        let lower = norm.to_lowercase();
        let blocked_prefixes = [
            "c:\\windows",
            "c:\\program files",
            "c:\\program files (x86)",
            "c:\\programdata\\microsoft",
            "c:\\system volume information",
            "c:\\$recycle.bin",
        ];
        for prefix in blocked_prefixes {
            if lower == prefix || lower.starts_with(&format!("{}\\", prefix)) {
                return true;
            }
        }
    }

    // macOS / Unix system roots (for safe local dev preview)
    #[cfg(not(target_os = "windows"))]
    {
        let blocked_prefixes = ["/System", "/Library", "/Applications", "/usr", "/bin", "/sbin", "/etc", "/var"];
        for prefix in blocked_prefixes {
            if norm == prefix || norm.starts_with(&format!("{}/", prefix)) {
                return true;
            }
        }
    }

    false
}

fn normalize(p: &Path) -> String {
    let s = p.to_string_lossy().to_string();
    s.trim_end_matches(['/', '\\']).to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn protects_home_and_never_touch() {
        let home = home_dir();
        assert!(is_protected_path(&home, &[]));
        assert!(is_protected_path(&home.join("Documents"), &[]));
        let custom = home.join("Projects").join("important");
        assert!(!is_protected_path(&custom, &[]));
        assert!(is_protected_path(
            &custom.join("file.txt"),
            &[custom.to_string_lossy().to_string()]
        ));
    }
}
