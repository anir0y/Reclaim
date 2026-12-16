use crate::models::{AppLeftover, InstalledApp};
use crate::safety::{home_dir, is_protected_path, load_settings};
use crate::scanner::dir_size;
use std::collections::HashSet;
use std::fs;
use std::path::PathBuf;
#[cfg(target_os = "windows")]
use std::path::Path;
#[cfg(target_os = "windows")]
use std::process::Command;

fn detect_launcher(name: &str, install_loc: Option<&str>, uninstall: Option<&str>) -> Option<String> {
    let hay = format!(
        "{} {} {}",
        name.to_lowercase(),
        install_loc.unwrap_or("").to_lowercase(),
        uninstall.unwrap_or("").to_lowercase()
    );
    if hay.contains("steam://") || hay.contains("steamapps") {
        return Some("Steam".to_string());
    }
    if hay.contains("epic games") || hay.contains("com.epicgames") {
        return Some("Epic Games".to_string());
    }
    if hay.contains("gog galaxy") || hay.contains("gog.com") {
        return Some("GOG Galaxy".to_string());
    }
    if hay.contains("xboxgames") || hay.contains("windowsapps") {
        return Some("Xbox".to_string());
    }
    if hay.contains("ubisoft") {
        return Some("Ubisoft Connect".to_string());
    }
    if hay.contains("battle.net") || hay.contains("blizzard") {
        return Some("Battle.net".to_string());
    }
    None
}

fn find_leftovers_for_app(app_name: &str, publisher: &str, never_touch: &[String]) -> Vec<AppLeftover> {
    let home = home_dir();
    let clean_name = app_name
        .split(['(', '-', '–'])
        .next()
        .unwrap_or(app_name)
        .trim()
        .to_lowercase();
    if clean_name.len() < 3 {
        return Vec::new();
    }
    let clean_pub = publisher.trim().to_lowercase();

    #[cfg(target_os = "windows")]
    let roots: Vec<(&str, PathBuf)> = {
        let local = dirs::data_local_dir().unwrap_or_else(|| home.join("AppData\\Local"));
        let roaming = dirs::config_dir().unwrap_or_else(|| home.join("AppData\\Roaming"));
        vec![
            ("AppData", roaming),
            ("LocalData", local.clone()),
            ("Temp", local.join("Temp")),
        ]
    };

    #[cfg(not(target_os = "windows"))]
    let roots: Vec<(&str, PathBuf)> = vec![
        ("AppData", home.join("Library/Application Support")),
        ("Cache", home.join("Library/Caches")),
        ("Logs", home.join("Library/Logs")),
    ];

    let mut out = Vec::new();
    let mut seen = HashSet::new();

    for (kind, root) in roots {
        let Ok(read) = fs::read_dir(&root) else {
            continue;
        };
        for entry in read.flatten() {
            let p = entry.path();
            if is_protected_path(&p, never_touch) {
                continue;
            }
            let fname = p
                .file_name()
                .map(|n| n.to_string_lossy().to_string())
                .unwrap_or_default();
            let lower = fname.to_lowercase();
            let matches_name = lower == clean_name
                || lower.contains(&clean_name)
                || (clean_name.len() >= 5 && clean_name.contains(&lower) && lower.len() >= 4);
            let matches_pub = !clean_pub.is_empty() && clean_pub.len() >= 4 && lower == clean_pub;

            if (matches_name || matches_pub) && seen.insert(p.clone()) {
                let (size, _) = dir_size(&p);
                if size > 0 {
                    out.push(AppLeftover {
                        path: p.to_string_lossy().to_string(),
                        name: fname,
                        size,
                        kind: kind.to_string(),
                    });
                }
            }
        }
    }
    out.sort_by(|a, b| b.size.cmp(&a.size));
    out
}

#[cfg(target_os = "windows")]
pub fn list_installed_apps() -> Vec<InstalledApp> {
    use winreg::enums::*;
    use winreg::RegKey;

    let settings = load_settings();
    let hives = [
        (HKEY_LOCAL_MACHINE, "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Uninstall"),
        (HKEY_LOCAL_MACHINE, "SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Uninstall"),
        (HKEY_CURRENT_USER, "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Uninstall"),
    ];

    let mut apps = Vec::new();
    let mut seen_names = HashSet::new();

    for (hive, subkey_path) in hives {
        let root = RegKey::predef(hive);
        let Ok(uninstall_key) = root.open_subkey(subkey_path) else {
            continue;
        };
        for key_name in uninstall_key.enum_keys().flatten() {
            let Ok(sub) = uninstall_key.open_subkey(&key_name) else {
                continue;
            };
            let Ok(name) = sub.get_value::<String, _>("DisplayName") else {
                continue;
            };
            let name = name.trim().to_string();
            if name.is_empty() {
                continue;
            }
            // Skip system components & Windows updates
            if sub.get_value::<u32, _>("SystemComponent").unwrap_or(0) == 1 {
                continue;
            }
            if !seen_names.insert(name.to_lowercase()) {
                continue;
            }

            let publisher = sub
                .get_value::<String, _>("Publisher")
                .unwrap_or_default()
                .trim()
                .to_string();
            let version = sub
                .get_value::<String, _>("DisplayVersion")
                .unwrap_or_default()
                .trim()
                .to_string();
            let install_location = sub
                .get_value::<String, _>("InstallLocation")
                .ok()
                .map(|s| s.trim().to_string())
                .filter(|s| !s.is_empty());
            let uninstall_string = sub
                .get_value::<String, _>("UninstallString")
                .ok()
                .map(|s| s.trim().to_string())
                .filter(|s| !s.is_empty());

            // Registry EstimatedSize is stored in KB
            let estimated_kb = sub.get_value::<u32, _>("EstimatedSize").unwrap_or(0) as u64;
            let mut estimated_size = estimated_kb.saturating_mul(1024);
            if estimated_size == 0 {
                if let Some(ref loc) = install_location {
                    let p = Path::new(loc);
                    if p.exists() {
                        estimated_size = dir_size(p).0;
                    }
                }
            }

            let launcher = detect_launcher(
                &name,
                install_location.as_deref(),
                uninstall_string.as_deref(),
            );
            let leftovers = find_leftovers_for_app(&name, &publisher, &settings.never_touch);

            apps.push(InstalledApp {
                id: key_name,
                name,
                publisher,
                version,
                install_location,
                uninstall_string,
                estimated_size,
                launcher,
                leftovers,
            });
        }
    }

    apps.sort_by(|a, b| b.estimated_size.cmp(&a.estimated_size));
    apps
}

#[cfg(not(target_os = "windows"))]
pub fn list_installed_apps() -> Vec<InstalledApp> {
    let settings = load_settings();
    let home = home_dir();
    let roots = [PathBuf::from("/Applications"), home.join("Applications")];
    let mut apps = Vec::new();
    let mut seen = HashSet::new();

    for root in roots {
        let Ok(read) = fs::read_dir(&root) else {
            continue;
        };
        for entry in read.flatten() {
            let p = entry.path();
            if p.extension().and_then(|e| e.to_str()) != Some("app") {
                continue;
            }
            let name = p
                .file_stem()
                .map(|s| s.to_string_lossy().to_string())
                .unwrap_or_default();
            if name.is_empty() || !seen.insert(name.to_lowercase()) {
                continue;
            }
            let (size, _) = dir_size(&p);
            let path_str = p.to_string_lossy().to_string();
            let launcher = detect_launcher(&name, Some(&path_str), None);
            let leftovers = find_leftovers_for_app(&name, "", &settings.never_touch);

            apps.push(InstalledApp {
                id: path_str.clone(),
                name,
                publisher: "Installed Application".to_string(),
                version: String::new(),
                install_location: Some(path_str),
                uninstall_string: None,
                estimated_size: size,
                launcher,
                leftovers,
            });
        }
    }

    apps.sort_by(|a, b| b.estimated_size.cmp(&a.estimated_size));
    apps.truncate(120);
    apps
}

pub fn launch_app_uninstaller(uninstall_string: &str) -> Result<(), String> {
    #[cfg(target_os = "windows")]
    {
        Command::new("cmd")
            .args(["/C", "start", "", uninstall_string])
            .spawn()
            .map_err(|e| format!("Failed to launch uninstaller: {}", e))?;
        Ok(())
    }
    #[cfg(not(target_os = "windows"))]
    {
        let _ = uninstall_string;
        Err("Native Windows uninstaller commands only run on Windows. You can still inspect and move leftovers to Trash.".to_string())
    }
}
