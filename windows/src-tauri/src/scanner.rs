use crate::models::{
    CleanupCategory, CleanupItem, DiskInfo, DuplicateFile, DuplicateGroup, FolderEntry, LargeFile,
    SmartCandidate, UsageSlice,
};
use crate::safety::{home_dir, is_protected_path, load_settings};
use chrono::Utc;
use rayon::prelude::*;
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::fs::{self, File};
use std::io::Read;
use std::path::{Path, PathBuf};
use std::time::UNIX_EPOCH;
use sysinfo::Disks;
use walkdir::WalkDir;

const ONE_YEAR_SECS: i64 = 365 * 24 * 60 * 60;

pub fn get_disk_info() -> DiskInfo {
    let disks = Disks::new_with_refreshed_list();
    let home = home_dir();

    // Find the disk whose mount point best matches the user's home directory
    let mut best: Option<&sysinfo::Disk> = None;
    let mut best_len = 0usize;

    for d in disks.list() {
        let mp = d.mount_point();
        if home.starts_with(mp) {
            let len = mp.as_os_str().len();
            if len >= best_len {
                best = Some(d);
                best_len = len;
            }
        }
    }

    let disk = best.or_else(|| disks.list().first());
    if let Some(d) = disk {
        let total = d.total_space();
        let free = d.available_space();
        let used = total.saturating_sub(free);
        let raw_name = d.name().to_string_lossy().trim().to_string();
        let mount = d.mount_point().to_string_lossy().to_string();
        let name = if raw_name.is_empty() {
            #[cfg(target_os = "windows")]
            {
                format!("Local Disk ({})", mount.trim_end_matches('\\'))
            }
            #[cfg(not(target_os = "windows"))]
            {
                "Macintosh HD".to_string()
            }
        } else {
            raw_name
        };

        DiskInfo {
            name,
            mount_point: mount,
            total,
            used,
            free,
            file_system: d.file_system().to_string_lossy().to_string(),
        }
    } else {
        DiskInfo {
            name: "Local Disk (C:)".to_string(),
            mount_point: "C:\\".to_string(),
            total: 1,
            used: 0,
            free: 1,
            file_system: "NTFS".to_string(),
        }
    }
}

fn modified_unix(meta: &fs::Metadata) -> Option<i64> {
    meta.modified()
        .ok()
        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
        .map(|d| d.as_secs() as i64)
}

/// Fast recursive directory size measurement (skips symlinks, tolerates permission errors).
pub fn dir_size(path: &Path) -> (u64, bool) {
    if let Ok(meta) = fs::symlink_metadata(path) {
        if meta.file_type().is_symlink() {
            return (0, false);
        }
        if meta.is_file() {
            return (meta.len(), false);
        }
    } else {
        return (0, true);
    }

    let mut total = 0u64;
    let mut partial = false;
    for entry in WalkDir::new(path).follow_links(false).into_iter() {
        match entry {
            Ok(e) => {
                if e.file_type().is_file() {
                    if let Ok(m) = e.metadata() {
                        total = total.saturating_add(m.len());
                    } else {
                        partial = true;
                    }
                }
            }
            Err(_) => {
                partial = true;
            }
        }
    }
    (total, partial)
}

pub fn scan_breakdown() -> Vec<UsageSlice> {
    let home = home_dir();

    #[cfg(target_os = "windows")]
    let local_app_data = dirs::data_local_dir().unwrap_or_else(|| home.join("AppData\\Local"));
    #[cfg(target_os = "windows")]
    let roaming_app_data = dirs::config_dir().unwrap_or_else(|| home.join("AppData\\Roaming"));

    #[cfg(target_os = "windows")]
    let specs: Vec<(&str, &str, &str, Vec<PathBuf>)> = vec![
        (
            "apps",
            "Applications",
            "User-installed Windows apps & programs",
            vec![local_app_data.join("Programs")],
        ),
        (
            "appData",
            "App Data",
            "Application state, profiles, and settings in AppData",
            vec![roaming_app_data],
        ),
        (
            "developer",
            "Developer",
            "Toolchains, SDKs, Cargo, npm, NuGet, and Gradle caches",
            vec![
                home.join(".cargo"),
                home.join(".rustup"),
                home.join(".nuget"),
                home.join(".gradle"),
                home.join(".m2"),
                home.join(".npm"),
                local_app_data.join("npm-cache"),
                local_app_data.join("pip"),
            ],
        ),
        (
            "documents",
            "Documents & Downloads",
            "Documents, Desktop, and Downloads folders",
            vec![home.join("Documents"), home.join("Desktop"), home.join("Downloads")],
        ),
        (
            "photos",
            "Pictures",
            "Pictures and camera imports",
            vec![home.join("Pictures")],
        ),
        (
            "movies",
            "Videos",
            "Videos and screen recordings",
            vec![home.join("Videos")],
        ),
        (
            "music",
            "Music",
            "Audio libraries and podcasts",
            vec![home.join("Music")],
        ),
        (
            "caches",
            "Temp & Caches",
            "Temporary files, shader caches, and browser caches",
            vec![
                local_app_data.join("Temp"),
                local_app_data.join("D3DSCache"),
                local_app_data.join("NVIDIA\\DXCache"),
            ],
        ),
    ];

    #[cfg(not(target_os = "windows"))]
    let specs: Vec<(&str, &str, &str, Vec<PathBuf>)> = vec![
        (
            "apps",
            "Applications",
            "Installed user applications",
            vec![home.join("Applications")],
        ),
        (
            "appData",
            "App Data",
            "Application Support and user configuration data",
            vec![home.join("Library/Application Support")],
        ),
        (
            "developer",
            "Developer",
            "Toolchains, SDKs, Cargo, npm, and build caches",
            vec![
                home.join(".cargo"),
                home.join(".rustup"),
                home.join(".npm"),
                home.join("Library/Developer"),
            ],
        ),
        (
            "documents",
            "Documents & Downloads",
            "Documents, Desktop, and Downloads folders",
            vec![home.join("Documents"), home.join("Desktop"), home.join("Downloads")],
        ),
        (
            "photos",
            "Pictures",
            "Pictures and photo libraries",
            vec![home.join("Pictures")],
        ),
        (
            "movies",
            "Videos",
            "Movies and screen recordings",
            vec![home.join("Movies")],
        ),
        (
            "music",
            "Music",
            "Audio libraries and podcasts",
            vec![home.join("Music")],
        ),
        (
            "caches",
            "Temp & Caches",
            "Temporary files and application caches",
            vec![home.join("Library/Caches"), home.join("Library/Logs")],
        ),
    ];

    let mut slices: Vec<UsageSlice> = specs
        .into_par_iter()
        .map(|(id, name, blurb, paths)| {
            let mut bytes = 0u64;
            let mut partial = false;
            let mut existing = Vec::new();
            for p in paths {
                if p.exists() {
                    existing.push(p.to_string_lossy().to_string());
                    let (b, part) = dir_size(&p);
                    bytes = bytes.saturating_add(b);
                    partial |= part;
                }
            }
            UsageSlice {
                id: id.to_string(),
                name: name.to_string(),
                blurb: blurb.to_string(),
                bytes,
                partial,
                paths: existing,
            }
        })
        .collect();

    let disk = get_disk_info();
    let accounted: u64 = slices.iter().map(|s| s.bytes).sum();
    let other_bytes = disk.used.saturating_sub(accounted);
    slices.push(UsageSlice {
        id: "other".to_string(),
        name: "System & Other".to_string(),
        blurb: "OS files, Windows system folders, and uncategorized space".to_string(),
        bytes: other_bytes,
        partial: false,
        paths: Vec::new(),
    });

    slices
}

fn collect_children_items(roots: &[PathBuf], never_touch: &[String], max_items: usize) -> Vec<CleanupItem> {
    let mut items = Vec::new();
    for root in roots {
        if !root.exists() {
            continue;
        }
        let Ok(read) = fs::read_dir(root) else {
            continue;
        };
        let entries: Vec<PathBuf> = read.filter_map(|e| e.ok().map(|x| x.path())).collect();
        let measured: Vec<CleanupItem> = entries
            .into_par_iter()
            .filter_map(|p| {
                if is_protected_path(&p, never_touch) {
                    return None;
                }
                let meta = fs::symlink_metadata(&p).ok()?;
                if meta.file_type().is_symlink() {
                    return None;
                }
                let (size, _) = if meta.is_dir() {
                    dir_size(&p)
                } else {
                    (meta.len(), false)
                };
                if size == 0 {
                    return None;
                }
                Some(CleanupItem {
                    path: p.to_string_lossy().to_string(),
                    name: p
                        .file_name()
                        .map(|n| n.to_string_lossy().to_string())
                        .unwrap_or_default(),
                    size,
                    modified_at: modified_unix(&meta),
                    is_dir: meta.is_dir(),
                })
            })
            .collect();
        items.extend(measured);
    }
    items.sort_by(|a, b| b.size.cmp(&a.size));
    items.truncate(max_items);
    items
}

fn find_dev_artifacts(home: &Path, never_touch: &[String]) -> Vec<CleanupItem> {
    let target_names = [
        "node_modules",
        ".next",
        ".nuxt",
        "__pycache__",
        ".pytest_cache",
        "target",
        ".gradle",
        "dist",
    ];
    let mut found = Vec::new();
    let skip_roots = [
        "AppData",
        "Library",
        ".cargo",
        ".rustup",
        ".git",
        ".Trash",
        "Pictures",
        "Music",
        "Videos",
        "Movies",
    ];

    let mut walker = WalkDir::new(home).max_depth(5).follow_links(false).into_iter();
    while let Some(Ok(entry)) = walker.next() {
        let depth = entry.depth();
        if depth == 0 {
            continue;
        }
        let name = entry.file_name().to_string_lossy();
        if entry.file_type().is_dir() {
            if depth == 1 && skip_roots.iter().any(|s| name.eq_ignore_ascii_case(s)) {
                walker.skip_current_dir();
                continue;
            }
            if name.starts_with('.') && name != ".next" && name != ".nuxt" && name != ".pytest_cache" && name != ".gradle" {
                walker.skip_current_dir();
                continue;
            }
            if target_names.contains(&name.as_ref()) {
                let path = entry.path().to_path_buf();
                if !is_protected_path(&path, never_touch) {
                    found.push(path);
                }
                walker.skip_current_dir();
            }
        }
    }

    let mut items: Vec<CleanupItem> = found
        .into_par_iter()
        .filter_map(|p| {
            let meta = fs::symlink_metadata(&p).ok()?;
            let (size, _) = dir_size(&p);
            if size < 5 * 1024 * 1024 {
                return None;
            }
            let parent_name = p
                .parent()
                .and_then(|par| par.file_name())
                .map(|n| n.to_string_lossy().to_string())
                .unwrap_or_default();
            let dir_name = p
                .file_name()
                .map(|n| n.to_string_lossy().to_string())
                .unwrap_or_default();
            Some(CleanupItem {
                path: p.to_string_lossy().to_string(),
                name: format!("{}/{}", parent_name, dir_name),
                size,
                modified_at: modified_unix(&meta),
                is_dir: true,
            })
        })
        .collect();

    items.sort_by(|a, b| b.size.cmp(&a.size));
    items.truncate(40);
    items
}

pub fn scan_cleanup() -> Vec<CleanupCategory> {
    let home = home_dir();
    let settings = load_settings();
    let never = &settings.never_touch;

    #[cfg(target_os = "windows")]
    let local = dirs::data_local_dir().unwrap_or_else(|| home.join("AppData\\Local"));

    #[cfg(target_os = "windows")]
    let temp_roots = vec![local.join("Temp")];
    #[cfg(not(target_os = "windows"))]
    let temp_roots = vec![home.join("Library/Caches")];

    #[cfg(target_os = "windows")]
    let shader_roots = vec![
        local.join("D3DSCache"),
        local.join("NVIDIA\\DXCache"),
        local.join("NVIDIA\\GLCache"),
        local.join("AMD\\DxCache"),
    ];
    #[cfg(not(target_os = "windows"))]
    let shader_roots = vec![home.join("Library/Logs")];

    #[cfg(target_os = "windows")]
    let pkg_roots = vec![
        local.join("npm-cache"),
        local.join("pip\\Cache"),
        home.join(".nuget\\packages"),
        home.join(".cargo\\registry\\cache"),
    ];
    #[cfg(not(target_os = "windows"))]
    let pkg_roots = vec![
        home.join(".npm/_cacache"),
        home.join(".cargo/registry/cache"),
    ];

    let temp_items = collect_children_items(&temp_roots, never, 60);
    let shader_items = collect_children_items(&shader_roots, never, 40);
    let pkg_items = collect_children_items(&pkg_roots, never, 40);
    let dev_items = find_dev_artifacts(&home, never);

    // Installers in Downloads (.exe, .msi, .zip, .dmg, .pkg)
    let mut installer_items = Vec::new();
    let downloads = home.join("Downloads");
    if let Ok(read) = fs::read_dir(&downloads) {
        for entry in read.flatten() {
            let p = entry.path();
            if is_protected_path(&p, never) {
                continue;
            }
            if let Some(ext) = p.extension().and_then(|e| e.to_str()) {
                let lower = ext.to_lowercase();
                if matches!(lower.as_str(), "exe" | "msi" | "msix" | "cab" | "dmg" | "pkg" | "iso") {
                    if let Ok(meta) = fs::symlink_metadata(&p) {
                        if meta.is_file() && meta.len() > 1024 * 1024 {
                            installer_items.push(CleanupItem {
                                path: p.to_string_lossy().to_string(),
                                name: p
                                    .file_name()
                                    .map(|n| n.to_string_lossy().to_string())
                                    .unwrap_or_default(),
                                size: meta.len(),
                                modified_at: modified_unix(&meta),
                                is_dir: false,
                            });
                        }
                    }
                }
            }
        }
    }
    installer_items.sort_by(|a, b| b.size.cmp(&a.size));

    let make_cat = |id: &str, name: &str, desc: &str, safety: &str, group_id: &str, items: Vec<CleanupItem>| {
        let total_size = items.iter().map(|i| i.size).sum();
        let item_count = items.len();
        CleanupCategory {
            id: id.to_string(),
            name: name.to_string(),
            description: desc.to_string(),
            safety: safety.to_string(),
            group_id: group_id.to_string(),
            total_size,
            item_count,
            items,
        }
    };

    vec![
        make_cat(
            "temp-caches",
            "Temporary Files & App Caches",
            "Rebuildable temporary files and app caches safe to send to Recycle Bin",
            "safe",
            "caches",
            temp_items,
        ),
        make_cat(
            "shader-logs",
            "Shader & Diagnostic Caches",
            "GPU shader caches (DirectX/NVIDIA/AMD) and diagnostic logs",
            "safe",
            "caches",
            shader_items,
        ),
        make_cat(
            "pkg-caches",
            "Package Manager Caches",
            "Downloaded npm, pip, NuGet, and Cargo archive caches",
            "safe",
            "developer",
            pkg_items,
        ),
        make_cat(
            "dev-builds",
            "Project Build & Dependency Folders",
            "Regenerable node_modules, target, .next, and dist folders (>5 MB)",
            "review",
            "developer",
            dev_items,
        ),
        make_cat(
            "installers",
            "Downloaded Installers",
            "Old setup files (.exe, .msi, .iso, .dmg) left in Downloads",
            "review",
            "documents",
            installer_items,
        ),
    ]
}

pub fn scan_folder(path_str: &str) -> Result<Vec<FolderEntry>, String> {
    let root = if path_str.is_empty() {
        home_dir()
    } else {
        PathBuf::from(path_str)
    };
    let settings = load_settings();
    let now = Utc::now().timestamp();

    let read = fs::read_dir(&root).map_err(|e| format!("Cannot read {}: {}", root.display(), e))?;
    let paths: Vec<PathBuf> = read.filter_map(|e| e.ok().map(|x| x.path())).collect();

    let mut entries: Vec<FolderEntry> = paths
        .into_par_iter()
        .filter_map(|p| {
            let meta = fs::symlink_metadata(&p).ok()?;
            if meta.file_type().is_symlink() {
                return None;
            }
            let is_dir = meta.is_dir();
            let (size, child_count) = if is_dir {
                let (sz, _) = dir_size(&p);
                let count = fs::read_dir(&p).map(|r| r.count()).unwrap_or(0);
                (sz, count)
            } else {
                (meta.len(), 0)
            };
            let modified_at = modified_unix(&meta);
            let is_stale = modified_at.is_some_and(|m| now - m > ONE_YEAR_SECS);
            let is_protected = is_protected_path(&p, &settings.never_touch);

            Some(FolderEntry {
                path: p.to_string_lossy().to_string(),
                name: p
                    .file_name()
                    .map(|n| n.to_string_lossy().to_string())
                    .unwrap_or_default(),
                size,
                is_dir,
                modified_at,
                is_stale,
                is_protected,
                child_count,
            })
        })
        .collect();

    entries.sort_by(|a, b| b.size.cmp(&a.size));
    Ok(entries)
}

pub fn scan_large_files(min_mb: u64) -> Vec<LargeFile> {
    let home = home_dir();
    let min_bytes = min_mb.max(10) * 1024 * 1024;
    let settings = load_settings();
    let mut results = Vec::new();

    for entry in WalkDir::new(&home).max_depth(6).follow_links(false).into_iter().flatten() {
        if !entry.file_type().is_file() {
            continue;
        }
        let p = entry.path();
        if is_protected_path(p, &settings.never_touch) {
            continue;
        }
        if let Ok(meta) = entry.metadata() {
            if meta.len() >= min_bytes {
                results.push(LargeFile {
                    path: p.to_string_lossy().to_string(),
                    name: p
                        .file_name()
                        .map(|n| n.to_string_lossy().to_string())
                        .unwrap_or_default(),
                    size: meta.len(),
                    extension: p
                        .extension()
                        .and_then(|e| e.to_str())
                        .unwrap_or("")
                        .to_lowercase(),
                    modified_at: modified_unix(&meta),
                    parent: p
                        .parent()
                        .map(|par| par.to_string_lossy().to_string())
                        .unwrap_or_default(),
                });
            }
        }
    }

    results.sort_by(|a, b| b.size.cmp(&a.size));
    results.truncate(150);
    results
}

fn partial_sha256(path: &Path) -> Option<String> {
    let mut f = File::open(path).ok()?;
    let mut buf = vec![0u8; 64 * 1024];
    let n = f.read(&mut buf).ok()?;
    let mut hasher = Sha256::new();
    hasher.update(&buf[..n]);
    Some(format!("{:x}", hasher.finalize()))
}

fn full_sha256(path: &Path) -> Option<String> {
    let mut f = File::open(path).ok()?;
    let mut hasher = Sha256::new();
    let mut buf = [0u8; 64 * 1024];
    loop {
        let n = f.read(&mut buf).ok()?;
        if n == 0 {
            break;
        }
        hasher.update(&buf[..n]);
    }
    Some(format!("{:x}", hasher.finalize()))
}

pub fn scan_duplicates() -> Vec<DuplicateGroup> {
    let home = home_dir();
    let settings = load_settings();
    let scan_roots = [
        home.join("Downloads"),
        home.join("Documents"),
        home.join("Desktop"),
        home.join("Pictures"),
        home.join("Videos"),
    ];

    let mut by_size: HashMap<u64, Vec<PathBuf>> = HashMap::new();
    for root in scan_roots {
        if !root.exists() {
            continue;
        }
        for entry in WalkDir::new(root).max_depth(5).follow_links(false).into_iter().flatten() {
            if !entry.file_type().is_file() {
                continue;
            }
            let p = entry.path();
            if is_protected_path(p, &settings.never_touch) {
                continue;
            }
            if let Ok(meta) = entry.metadata() {
                // Only consider files >= 1 MB for fast, high-value duplicate detection
                if meta.len() >= 1024 * 1024 {
                    by_size.entry(meta.len()).or_default().push(p.to_path_buf());
                }
            }
        }
    }

    let size_candidates: Vec<(u64, Vec<PathBuf>)> = by_size
        .into_iter()
        .filter(|(_, paths)| paths.len() >= 2)
        .collect();

    let mut groups: Vec<DuplicateGroup> = size_candidates
        .into_par_iter()
        .flat_map(|(size, paths)| {
            // Phase 1: partial 64KB hash
            let mut by_partial: HashMap<String, Vec<PathBuf>> = HashMap::new();
            for p in paths {
                if let Some(h) = partial_sha256(&p) {
                    by_partial.entry(h).or_default().push(p);
                }
            }
            // Phase 2: full SHA-256 on collisions
            let mut by_full: HashMap<String, Vec<PathBuf>> = HashMap::new();
            for (_, ps) in by_partial {
                if ps.len() < 2 {
                    continue;
                }
                for p in ps {
                    if let Some(h) = full_sha256(&p) {
                        by_full.entry(h).or_default().push(p);
                    }
                }
            }

            by_full
                .into_iter()
                .filter(|(_, ps)| ps.len() >= 2)
                .map(|(hash, ps)| {
                    let mut files: Vec<DuplicateFile> = ps
                        .into_iter()
                        .map(|p| {
                            let modified_at = fs::metadata(&p).ok().and_then(|m| modified_unix(&m));
                            DuplicateFile {
                                path: p.to_string_lossy().to_string(),
                                name: p
                                    .file_name()
                                    .map(|n| n.to_string_lossy().to_string())
                                    .unwrap_or_default(),
                                modified_at,
                                is_original: false,
                            }
                        })
                        .collect();
                    // Oldest file is marked as the protected original
                    files.sort_by_key(|f| f.modified_at.unwrap_or(i64::MAX));
                    if let Some(first) = files.first_mut() {
                        first.is_original = true;
                    }
                    let wasted_bytes = size.saturating_mul((files.len() as u64).saturating_sub(1));
                    DuplicateGroup {
                        hash,
                        size,
                        wasted_bytes,
                        files,
                    }
                })
                .collect::<Vec<_>>()
        })
        .collect();

    groups.sort_by(|a, b| b.wasted_bytes.cmp(&a.wasted_bytes));
    groups.truncate(60);
    groups
}

pub fn scan_smart_candidates() -> Vec<SmartCandidate> {
    let home = home_dir();
    let settings = load_settings();
    let now = Utc::now().timestamp();
    let targets = [
        ("Downloads", home.join("Downloads")),
        ("Desktop", home.join("Desktop")),
    ];

    let mut out = Vec::new();
    for (loc, root) in targets {
        let Ok(read) = fs::read_dir(&root) else {
            continue;
        };
        for entry in read.flatten() {
            let p = entry.path();
            if is_protected_path(&p, &settings.never_touch) {
                continue;
            }
            let Ok(meta) = fs::symlink_metadata(&p) else {
                continue;
            };
            if meta.file_type().is_symlink() {
                continue;
            }
            let name = p
                .file_name()
                .map(|n| n.to_string_lossy().to_string())
                .unwrap_or_default();
            if name.starts_with('.') {
                continue;
            }
            let is_dir = meta.is_dir();
            let size = if is_dir { dir_size(&p).0 } else { meta.len() };
            let modified_at = modified_unix(&meta);
            let age_days = modified_at.map(|m| (now - m) / 86400).unwrap_or(0);
            let ext = p
                .extension()
                .and_then(|e| e.to_str())
                .unwrap_or("")
                .to_lowercase();

            let (rule_hint, rule_reason) = if matches!(ext.as_str(), "exe" | "msi" | "dmg" | "pkg" | "iso") {
                ("safe", "Installer package — usually safe to remove after setup")
            } else if matches!(ext.as_str(), "zip" | "7z" | "rar" | "tar" | "gz") && age_days > 30 {
                ("review", "Archive older than 30 days — verify if already extracted")
            } else if age_days > 180 {
                ("review", "Untouched for over 6 months")
            } else {
                ("keep", "Recently active item")
            };

            out.push(SmartCandidate {
                path: p.to_string_lossy().to_string(),
                name,
                size,
                is_dir,
                modified_at,
                location: loc.to_string(),
                rule_hint: rule_hint.to_string(),
                rule_reason: rule_reason.to_string(),
            });
        }
    }

    out.sort_by(|a, b| b.size.cmp(&a.size));
    out.truncate(80);
    out
}
