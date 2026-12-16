import { invoke } from "@tauri-apps/api/core";
import type {
  AiProviderInfo,
  AiRecommendation,
  AppSettings,
  ArchiveRecord,
  CleanupCategory,
  CompressRequest,
  DiskInfo,
  DuplicateGroup,
  FolderEntry,
  HistoryEntry,
  InstalledApp,
  LargeFile,
  SevenZipStatus,
  SmartCandidate,
  TrashResult,
  UsageSlice,
} from "../types";

export const api = {
  getHomeDir: () => invoke<string>("get_home_dir"),
  getDiskInfo: () => invoke<DiskInfo>("get_disk_info"),
  scanBreakdown: () => invoke<UsageSlice[]>("scan_breakdown"),
  scanCleanup: () => invoke<CleanupCategory[]>("scan_cleanup"),
  scanFolder: (path: string) => invoke<FolderEntry[]>("scan_folder", { path }),
  scanLargeFiles: (minMb: number) => invoke<LargeFile[]>("scan_large_files", { minMb }),
  scanDuplicates: () => invoke<DuplicateGroup[]>("scan_duplicates"),
  scanSmartCandidates: () => invoke<SmartCandidate[]>("scan_smart_candidates"),
  moveToTrash: (items: [string, number][], source: string) =>
    invoke<TrashResult>("move_to_trash", { items, source }),
  getHistory: () => invoke<HistoryEntry[]>("get_history"),
  restoreHistory: (ids: string[]) => invoke<HistoryEntry[]>("restore_history", { ids }),
  purgeHistory: (ids: string[]) => invoke<HistoryEntry[]>("purge_history", { ids }),
  clearHistory: () => invoke<HistoryEntry[]>("clear_history"),
  revealPath: (path: string) => invoke<void>("reveal_path", { path }),
  getSettings: () => invoke<AppSettings>("get_settings"),
  saveSettings: (settings: AppSettings) => invoke<AppSettings>("save_settings", { settings }),
  addNeverTouch: (path: string) => invoke<AppSettings>("add_never_touch", { path }),
  detectAiProviders: () => invoke<AiProviderInfo[]>("detect_ai_providers"),
  previewAiPrompt: (candidates: SmartCandidate[]) =>
    invoke<string>("preview_ai_prompt", { candidates }),
  runAiTriage: (provider: string, candidates: SmartCandidate[]) =>
    invoke<AiRecommendation[]>("run_ai_triage", { provider, candidates }),
  listInstalledApps: () => invoke<InstalledApp[]>("list_installed_apps"),
  launchUninstaller: (uninstallString: string) =>
    invoke<void>("launch_uninstaller", { uninstallString }),
  sevenZipStatus: () => invoke<SevenZipStatus>("seven_zip_status"),
  compressPath: (request: CompressRequest) =>
    invoke<ArchiveRecord>("compress_path", { request }),
  listArchives: () => invoke<ArchiveRecord[]>("list_archives"),
  verifyArchive: (id: string) => invoke<ArchiveRecord[]>("verify_archive", { id }),
  removeArchiveRecord: (id: string) => invoke<ArchiveRecord[]>("remove_archive_record", { id }),
};

export function formatBytes(bytes: number): string {
  if (!Number.isFinite(bytes) || bytes <= 0) return "0 B";
  const units = ["B", "KB", "MB", "GB", "TB"];
  let value = bytes;
  let idx = 0;
  while (value >= 1000 && idx < units.length - 1) {
    value /= 1000;
    idx++;
  }
  const digits = idx === 0 ? 0 : value >= 100 ? 0 : value >= 10 ? 1 : 2;
  return `${value.toFixed(digits)} ${units[idx]}`;
}

export function relativeTime(unixSecs: number | null): string {
  if (!unixSecs) return "—";
  const diff = Math.max(0, Math.floor(Date.now() / 1000) - unixSecs);
  if (diff < 60) return "just now";
  if (diff < 3600) return `${Math.floor(diff / 60)}m ago`;
  if (diff < 86400) return `${Math.floor(diff / 3600)}h ago`;
  const days = Math.floor(diff / 86400);
  if (days < 30) return `${days}d ago`;
  if (days < 365) return `${Math.floor(days / 30)}mo ago`;
  return `${Math.floor(days / 365)}y ago`;
}

export function shortPath(path: string, homeDir: string): string {
  if (homeDir && path.startsWith(homeDir)) {
    return "~" + path.slice(homeDir.length);
  }
  return path;
}

export function groupColorVar(groupId: string): string {
  const known = new Set([
    "apps",
    "appData",
    "ios",
    "messages",
    "developer",
    "documents",
    "photos",
    "movies",
    "music",
    "caches",
    "trash",
  ]);
  return `var(--group-${known.has(groupId) ? groupId : "other"})`;
}
