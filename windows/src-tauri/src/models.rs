use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DiskInfo {
    pub name: String,
    pub mount_point: String,
    pub total: u64,
    pub used: u64,
    pub free: u64,
    pub file_system: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UsageSlice {
    pub id: String,
    pub name: String,
    pub blurb: String,
    pub bytes: u64,
    pub partial: bool,
    pub paths: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CleanupItem {
    pub path: String,
    pub name: String,
    pub size: u64,
    pub modified_at: Option<i64>,
    pub is_dir: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CleanupCategory {
    pub id: String,
    pub name: String,
    pub description: String,
    pub safety: String, // "safe" | "review"
    pub group_id: String,
    pub total_size: u64,
    pub item_count: usize,
    pub items: Vec<CleanupItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FolderEntry {
    pub path: String,
    pub name: String,
    pub size: u64,
    pub is_dir: bool,
    pub modified_at: Option<i64>,
    pub is_stale: bool,
    pub is_protected: bool,
    pub child_count: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct LargeFile {
    pub path: String,
    pub name: String,
    pub size: u64,
    pub extension: String,
    pub modified_at: Option<i64>,
    pub parent: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DuplicateFile {
    pub path: String,
    pub name: String,
    pub modified_at: Option<i64>,
    pub is_original: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DuplicateGroup {
    pub hash: String,
    pub size: u64,
    pub wasted_bytes: u64,
    pub files: Vec<DuplicateFile>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct HistoryEntry {
    pub id: String,
    pub original_path: String,
    pub name: String,
    pub size: u64,
    pub source: String,
    pub removed_at: i64,
    pub status: String, // "trashed" | "restored" | "purged"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TrashResult {
    pub entries: Vec<HistoryEntry>,
    pub freed_bytes: u64,
    pub errors: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SmartCandidate {
    pub path: String,
    pub name: String,
    pub size: u64,
    pub is_dir: bool,
    pub modified_at: Option<i64>,
    pub location: String,
    pub rule_hint: String, // "safe" | "review" | "keep"
    pub rule_reason: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AiProviderInfo {
    pub id: String,
    pub name: String,
    pub command: String,
    pub available: bool,
    pub resolved_path: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AiRecommendation {
    pub path: String,
    pub verdict: String, // "safe" | "review" | "keep"
    pub reason: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AppSettings {
    pub appearance: String, // "system" | "light" | "dark"
    pub ai_provider: String, // "claude" | "agy" | "codex" | "openrouter"
    pub openrouter_model: String,
    pub never_touch: Vec<String>,
    pub large_file_threshold_mb: u64,
}

impl Default for AppSettings {
    fn default() -> Self {
        Self {
            appearance: "system".to_string(),
            ai_provider: "claude".to_string(),
            openrouter_model: "anthropic/claude-sonnet-4".to_string(),
            never_touch: Vec::new(),
            large_file_threshold_mb: 100,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AppLeftover {
    pub path: String,
    pub name: String,
    pub size: u64,
    pub kind: String, // "AppData" | "Cache" | "Config" | "Logs"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct InstalledApp {
    pub id: String,
    pub name: String,
    pub publisher: String,
    pub version: String,
    pub install_location: Option<String>,
    pub uninstall_string: Option<String>,
    pub estimated_size: u64,
    pub launcher: Option<String>, // "Steam" | "Epic Games" | "GOG Galaxy" | "Xbox" | None
    pub leftovers: Vec<AppLeftover>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SevenZipStatus {
    pub available: bool,
    pub path: Option<String>,
    pub version: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ArchiveRecord {
    pub id: String,
    pub source_path: String,
    pub source_name: String,
    pub archive_path: String,
    pub original_size: u64,
    pub archive_size: u64,
    pub created_at: i64,
    pub verified: bool,
    pub level: u8,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CompressRequest {
    pub source_path: String,
    pub destination_dir: Option<String>,
    pub level: u8, // 1 (Fast), 5 (Normal), 9 (Ultra)
    pub verify: bool,
}
