import {
  Archive,
  Clock,
  Copy,
  FileArchive,
  HardDrive,
  LayoutGrid,
  PackageMinus,
  Settings,
  Sparkles,
  UserCircle2,
  Wand2,
} from "lucide-react";
import { formatBytes } from "../lib/tauri";
import type { DiskInfo, ToolId } from "../types";
import { LinearMeter } from "./Design";
import { ReclaimMark } from "./Mark";

const ICONS: Record<ToolId, React.ReactNode> = {
  cleanUp: <Sparkles size={14} />,
  smart: <Wand2 size={14} />,
  apps: <PackageMinus size={14} />,
  large: <HardDrive size={14} />,
  duplicates: <Copy size={14} />,
  storage: <LayoutGrid size={14} />,
  compress: <Archive size={14} />,
  archives: <FileArchive size={14} />,
  history: <Clock size={14} />,
  settings: <Settings size={14} />,
  author: <UserCircle2 size={14} />,
};

const LABELS: Record<ToolId, string> = {
  cleanUp: "Clean Up",
  smart: "Smart Cleanup",
  apps: "Uninstall Apps",
  large: "Large Files",
  duplicates: "Duplicates",
  storage: "Storage Map",
  compress: "Compress",
  archives: "Archives",
  history: "Recently Removed",
  settings: "Settings",
  author: "Author",
};

export function Sidebar({
  active,
  onSelect,
  disk,
  badges,
}: {
  active: ToolId;
  onSelect: (id: ToolId) => void;
  disk: DiskInfo | null;
  badges: Partial<Record<ToolId, string>>;
}) {
  const fraction = disk && disk.total > 0 ? disk.used / disk.total : 0;
  const tint =
    fraction > 0.88 ? "var(--danger)" : fraction > 0.72 ? "var(--review)" : "var(--accent)";

  const renderRow = (id: ToolId) => {
    const selected = active === id;
    const badge = badges[id];
    return (
      <button
        key={id}
        className={`nav-row ${selected ? "selected" : ""}`}
        onClick={() => onSelect(id)}
      >
        <span className="nav-row-icon">{ICONS[id]}</span>
        <span style={{ overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
          {LABELS[id]}
        </span>
        {badge && <span className="nav-badge">{badge}</span>}
      </button>
    );
  };

  return (
    <aside className="sidebar">
      <div className="brand-row">
        <div className="brand-icon">
          <ReclaimMark size={17} />
        </div>
        <span className="brand-name">Reclaim</span>
        <span className="version-pill">v1.0.0</span>
      </div>

      <div className="nav-section">CLEANUP</div>
      {renderRow("cleanUp")}
      {renderRow("smart")}
      {renderRow("apps")}

      <div className="nav-section">INSPECT</div>
      {renderRow("large")}
      {renderRow("duplicates")}
      {renderRow("storage")}

      <div className="nav-section">ARCHIVE</div>
      {renderRow("compress")}
      {renderRow("archives")}

      <div className="nav-divider" />
      {renderRow("history")}

      <div style={{ flex: 1 }} />

      {disk && (
        <button
          className="disk-summary"
          onClick={() => onSelect("storage")}
          title="Open Storage Map"
        >
          <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
            <HardDrive size={12.5} style={{ color: tint }} />
            <span
              style={{
                fontSize: 12.5,
                fontWeight: 600,
                overflow: "hidden",
                textOverflow: "ellipsis",
                whiteSpace: "nowrap",
              }}
            >
              {disk.name}
            </span>
            <span className="mono" style={{ marginLeft: "auto", fontSize: 10.5, fontWeight: 600, color: tint }}>
              {Math.round(fraction * 100)}%
            </span>
          </div>
          <LinearMeter fraction={fraction} tint={tint} height={6} />
          <div style={{ display: "flex", justifyContent: "space-between", fontSize: 11 }}>
            <span style={{ color: "var(--text-2)", fontWeight: 500 }}>
              {formatBytes(disk.free)} free
            </span>
            <span style={{ color: "var(--text-3)", fontSize: 10.5 }}>
              of {formatBytes(disk.total)}
            </span>
          </div>
        </button>
      )}

      {renderRow("settings")}
      {renderRow("author")}
    </aside>
  );
}
