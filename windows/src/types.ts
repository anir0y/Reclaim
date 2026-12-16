export type ToolId =
  | "cleanUp"
  | "smart"
  | "apps"
  | "large"
  | "duplicates"
  | "storage"
  | "compress"
  | "archives"
  | "history"
  | "settings"
  | "author";

export interface ToolMeta {
  id: ToolId;
  label: string;
  subtitle: string;
}

export const TOOLS: Record<ToolId, ToolMeta> = {
  cleanUp: {
    id: "cleanUp",
    label: "Clean Up",
    subtitle: "Safely reclaim space from caches, logs, and old build folders",
  },
  smart: {
    id: "smart",
    label: "Smart Cleanup",
    subtitle: "Triage Downloads, Desktop, and leftovers with local AI or rules",
  },
  apps: {
    id: "apps",
    label: "Uninstall Apps",
    subtitle: "Remove Windows apps cleanly along with AppData leftovers",
  },
  large: {
    id: "large",
    label: "Large Files",
    subtitle: "Inspect files over 100 MB across your user folder",
  },
  duplicates: {
    id: "duplicates",
    label: "Duplicates",
    subtitle: "Find byte-for-byte duplicate files while protecting originals",
  },
  storage: {
    id: "storage",
    label: "Storage Map",
    subtitle: "Explore your home folder with interactive Treemap & Sunburst views",
  },
  compress: {
    id: "compress",
    label: "Compress",
    subtitle: "Create integrity-verified 7-Zip archives without touching originals",
  },
  archives: {
    id: "archives",
    label: "Archives",
    subtitle: "Browse and verify your compression history",
  },
  history: {
    id: "history",
    label: "Recently Removed",
    subtitle: "Restore items moved to Recycle Bin or purge them permanently",
  },
  settings: {
    id: "settings",
    label: "Settings",
    subtitle: "Appearance, local AI CLI providers, permissions, and exclusions",
  },
  author: {
    id: "author",
    label: "Author",
    subtitle: "Built by Animesh Roy (@anir0y)",
  },
};

export interface DiskInfo {
  name: string;
  mountPoint: string;
  total: number;
  used: number;
  free: number;
  fileSystem: string;
}

export interface UsageSlice {
  id: string;
  name: string;
  blurb: string;
  bytes: number;
  partial: boolean;
  paths: string[];
}

export interface CleanupItem {
  path: string;
  name: string;
  size: number;
  modifiedAt: number | null;
  isDir: boolean;
}

export interface CleanupCategory {
  id: string;
  name: string;
  description: string;
  safety: "safe" | "review";
  groupId: string;
  totalSize: number;
  itemCount: number;
  items: CleanupItem[];
}

export interface FolderEntry {
  path: string;
  name: string;
  size: number;
  isDir: boolean;
  modifiedAt: number | null;
  isStale: boolean;
  isProtected: boolean;
  childCount: number;
}

export interface LargeFile {
  path: string;
  name: string;
  size: number;
  extension: string;
  modifiedAt: number | null;
  parent: string;
}

export interface DuplicateFile {
  path: string;
  name: string;
  modifiedAt: number | null;
  isOriginal: boolean;
}

export interface DuplicateGroup {
  hash: string;
  size: number;
  wastedBytes: number;
  files: DuplicateFile[];
}

export interface HistoryEntry {
  id: string;
  originalPath: string;
  name: string;
  size: number;
  source: string;
  removedAt: number;
  status: "trashed" | "restored" | "purged";
}

export interface TrashResult {
  entries: HistoryEntry[];
  freedBytes: number;
  errors: string[];
}

export interface SmartCandidate {
  path: string;
  name: string;
  size: number;
  isDir: boolean;
  modifiedAt: number | null;
  location: string;
  ruleHint: "safe" | "review" | "keep";
  ruleReason: string;
}

export interface AiProviderInfo {
  id: string;
  name: string;
  command: string;
  available: boolean;
  resolvedPath: string | null;
}

export interface AiRecommendation {
  path: string;
  verdict: "safe" | "review" | "keep";
  reason: string;
}

export interface AppSettings {
  appearance: "system" | "light" | "dark";
  aiProvider: "claude" | "agy" | "codex" | "openrouter";
  openrouterModel: string;
  neverTouch: string[];
  largeFileThresholdMb: number;
}

export interface ToastBanner {
  id: string;
  message: string;
  isError?: boolean;
  entries?: HistoryEntry[];
}

export interface AppLeftover {
  path: string;
  name: string;
  size: number;
  kind: string;
}

export interface InstalledApp {
  id: string;
  name: string;
  publisher: string;
  version: string;
  installLocation: string | null;
  uninstallString: string | null;
  estimatedSize: number;
  launcher: string | null;
  leftovers: AppLeftover[];
}

export interface SevenZipStatus {
  available: boolean;
  path: string | null;
  version: string | null;
}

export interface ArchiveRecord {
  id: string;
  sourcePath: string;
  sourceName: string;
  archivePath: string;
  originalSize: number;
  archiveSize: number;
  createdAt: number;
  verified: boolean;
  level: number;
}

export interface CompressRequest {
  sourcePath: string;
  destinationDir?: string | null;
  level: number;
  verify: boolean;
}
