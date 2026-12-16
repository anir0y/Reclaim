use crate::models::{ArchiveRecord, CompressRequest, SevenZipStatus};
use crate::safety::support_dir;
use crate::scanner::dir_size;
use chrono::Utc;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;
use uuid::Uuid;

fn archives_path() -> PathBuf {
    support_dir().join("archives.json")
}

pub fn load_archives() -> Vec<ArchiveRecord> {
    fs::read_to_string(archives_path())
        .ok()
        .and_then(|s| serde_json::from_str(&s).ok())
        .unwrap_or_default()
}

fn save_archives(records: &[ArchiveRecord]) -> Result<(), String> {
    let json = serde_json::to_string_pretty(records).map_err(|e| e.to_string())?;
    fs::write(archives_path(), json).map_err(|e| e.to_string())
}

pub fn find_seven_zip() -> Option<String> {
    #[cfg(target_os = "windows")]
    {
        let candidates = [
            "C:\\Program Files\\7-Zip\\7z.exe",
            "C:\\Program Files (x86)\\7-Zip\\7z.exe",
        ];
        for c in candidates {
            if Path::new(c).exists() {
                return Some(c.to_string());
            }
        }
        if let Ok(out) = Command::new("where").arg("7z").output() {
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
        None
    }

    #[cfg(not(target_os = "windows"))]
    {
        for bin in ["7zz", "7z"] {
            if let Ok(out) = Command::new("which").arg(bin).output() {
                if out.status.success() {
                    let s = String::from_utf8_lossy(&out.stdout).trim().to_string();
                    if !s.is_empty() {
                        return Some(s);
                    }
                }
            }
            for dir in ["/opt/homebrew/bin", "/usr/local/bin"] {
                let candidate = Path::new(dir).join(bin);
                if candidate.exists() {
                    return Some(candidate.to_string_lossy().to_string());
                }
            }
        }
        None
    }
}

pub fn seven_zip_status() -> SevenZipStatus {
    let Some(path) = find_seven_zip() else {
        return SevenZipStatus {
            available: false,
            path: None,
            version: None,
        };
    };

    let version = Command::new(&path)
        .arg("i")
        .output()
        .ok()
        .and_then(|o| {
            String::from_utf8_lossy(&o.stdout)
                .lines()
                .find(|l| l.contains("7-Zip"))
                .map(|l| l.trim().to_string())
        });

    SevenZipStatus {
        available: true,
        path: Some(path),
        version,
    }
}

pub fn compress_path(req: CompressRequest) -> Result<ArchiveRecord, String> {
    let bin = find_seven_zip().ok_or_else(|| {
        "7-Zip (7z) was not found. Install 7-Zip from 7-zip.org (or `winget install 7zip.7zip`)."
            .to_string()
    })?;

    let source = Path::new(&req.source_path);
    if !source.exists() {
        return Err(format!("Source path does not exist: {}", req.source_path));
    }

    let source_name = source
        .file_name()
        .map(|n| n.to_string_lossy().to_string())
        .unwrap_or_else(|| "archive".to_string());

    let dest_dir = req
        .destination_dir
        .filter(|s| !s.trim().is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| {
            source
                .parent()
                .map(Path::to_path_buf)
                .unwrap_or_else(|| PathBuf::from("."))
        });

    let stamp = Utc::now().format("%Y%m%d-%H%M%S");
    let archive_file = dest_dir.join(format!("{}-{}.7z", source_name, stamp));
    let archive_str = archive_file.to_string_lossy().to_string();

    let (original_size, _) = dir_size(source);
    let level = req.level.clamp(1, 9);

    let out = Command::new(&bin)
        .args([
            "a",
            "-t7z",
            &format!("-mx={}", level),
            "-y",
            &archive_str,
            &req.source_path,
        ])
        .output()
        .map_err(|e| format!("Failed to run 7-Zip: {}", e))?;

    if !out.status.success() {
        let err = String::from_utf8_lossy(&out.stderr).trim().to_string();
        return Err(if err.is_empty() {
            format!("7-Zip exited with status {}", out.status)
        } else {
            err
        });
    }

    let mut verified = false;
    if req.verify {
        let test = Command::new(&bin)
            .args(["t", &archive_str])
            .output()
            .map_err(|e| format!("Failed to verify archive: {}", e))?;
        if !test.status.success() {
            let _ = fs::remove_file(&archive_file);
            return Err("Archive integrity verification failed; partial archive removed.".to_string());
        }
        verified = true;
    }

    let archive_size = fs::metadata(&archive_file).map(|m| m.len()).unwrap_or(0);
    let record = ArchiveRecord {
        id: Uuid::new_v4().to_string(),
        source_path: req.source_path,
        source_name,
        archive_path: archive_str,
        original_size,
        archive_size,
        created_at: Utc::now().timestamp(),
        verified,
        level,
    };

    let mut records = load_archives();
    records.insert(0, record.clone());
    records.truncate(200);
    save_archives(&records)?;

    Ok(record)
}

pub fn verify_archive_record(id: &str) -> Result<Vec<ArchiveRecord>, String> {
    let bin = find_seven_zip().ok_or_else(|| "7-Zip not found".to_string())?;
    let mut records = load_archives();
    let rec = records
        .iter_mut()
        .find(|r| r.id == id)
        .ok_or_else(|| "Archive record not found".to_string())?;

    if !Path::new(&rec.archive_path).exists() {
        return Err("Archive file no longer exists on disk".to_string());
    }

    let out = Command::new(&bin)
        .args(["t", &rec.archive_path])
        .output()
        .map_err(|e| format!("Verification failed: {}", e))?;
    if !out.status.success() {
        rec.verified = false;
        save_archives(&records)?;
        return Err("7-Zip integrity check failed!".to_string());
    }
    rec.verified = true;
    save_archives(&records)?;
    Ok(records)
}

pub fn remove_archive_record(id: &str) -> Result<Vec<ArchiveRecord>, String> {
    let mut records = load_archives();
    records.retain(|r| r.id != id);
    save_archives(&records)?;
    Ok(records)
}
