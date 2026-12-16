import { useMemo, useState } from "react";
import {
  ChevronDown,
  ChevronRight,
  FolderOpen,
  HardDrive,
  RefreshCw,
  ShieldBan,
  Sparkles,
} from "lucide-react";
import {
  Check,
  HoldButton,
  SectionLabel,
  StorageBar,
  StorageRing,
  Tag,
  Working,
} from "../components/Design";
import { api, formatBytes, groupColorVar, relativeTime, shortPath } from "../lib/tauri";
import type { CleanupCategory, DiskInfo, UsageSlice } from "../types";

export function CleanUpScreen({
  disk,
  homeDir,
  slices,
  measuring,
  categories,
  scanning,
  busy,
  onRescan,
  onTrash,
  onNeverTouch,
  onOpenFolderInMap,
}: {
  disk: DiskInfo | null;
  homeDir: string;
  slices: UsageSlice[];
  measuring: boolean;
  categories: CleanupCategory[];
  scanning: boolean;
  busy: boolean;
  onRescan: () => void;
  onTrash: (items: [string, number][], source: string) => Promise<void>;
  onNeverTouch: (path: string) => Promise<void>;
  onOpenFolderInMap: (path: string) => void;
}) {
  const [hoveredSlice, setHoveredSlice] = useState<string | null>(null);
  const [expanded, setExpanded] = useState<Record<string, boolean>>({});
  const [selectedPaths, setSelectedPaths] = useState<Set<string>>(new Set());

  const safeCategories = useMemo(
    () => categories.filter((c) => c.safety === "safe"),
    [categories],
  );
  const reviewCategories = useMemo(
    () => categories.filter((c) => c.safety === "review"),
    [categories],
  );

  const safeTotal = useMemo(
    () => safeCategories.reduce((sum, c) => sum + c.totalSize, 0),
    [safeCategories],
  );

  const allItemsMap = useMemo(() => {
    const m = new Map<string, number>();
    for (const cat of categories) {
      for (const item of cat.items) {
        m.set(item.path, item.size);
      }
    }
    return m;
  }, [categories]);

  const selectedEntries = useMemo(() => {
    const out: [string, number][] = [];
    for (const p of selectedPaths) {
      const sz = allItemsMap.get(p);
      if (sz !== undefined) out.push([p, sz]);
    }
    return out;
  }, [selectedPaths, allItemsMap]);

  const selectedBytes = useMemo(
    () => selectedEntries.reduce((acc, [, sz]) => acc + sz, 0),
    [selectedEntries],
  );

  const toggleCategory = (cat: CleanupCategory) => {
    const next = new Set(selectedPaths);
    const allIn = cat.items.length > 0 && cat.items.every((i) => next.has(i.path));
    for (const i of cat.items) {
      if (allIn) next.delete(i.path);
      else next.add(i.path);
    }
    setSelectedPaths(next);
  };

  const toggleItem = (path: string) => {
    const next = new Set(selectedPaths);
    if (next.has(path)) next.delete(path);
    else next.add(path);
    setSelectedPaths(next);
  };

  const selectAllSafe = () => {
    const next = new Set(selectedPaths);
    for (const cat of safeCategories) {
      for (const i of cat.items) next.add(i.path);
    }
    setSelectedPaths(next);
  };

  const usedFraction = disk && disk.total > 0 ? disk.used / disk.total : 0;
  const ringTint =
    usedFraction > 0.88 ? "var(--danger)" : usedFraction > 0.72 ? "var(--review)" : "var(--accent)";
  const hoveredGroup = slices.find((s) => s.id === hoveredSlice) ?? null;

  const renderCategory = (cat: CleanupCategory) => {
    const isOpen = !!expanded[cat.id];
    const selectedCount = cat.items.filter((i) => selectedPaths.has(i.path)).length;
    const allSelected = cat.items.length > 0 && selectedCount === cat.items.length;
    const mixed = selectedCount > 0 && !allSelected;
    const isSafe = cat.safety === "safe";

    return (
      <div key={cat.id} className="card" style={{ padding: 0, overflow: "hidden" }}>
        <div
          onClick={() => setExpanded((prev) => ({ ...prev, [cat.id]: !prev[cat.id] }))}
          style={{
            display: "flex",
            alignItems: "center",
            gap: 12,
            padding: "14px 16px",
            cursor: "pointer",
          }}
        >
          <Check
            on={allSelected}
            mixed={mixed}
            color={isSafe ? "var(--safe)" : "var(--review)"}
            onChange={() => toggleCategory(cat)}
          />
          <span
            style={{
              width: 8,
              height: 8,
              borderRadius: 999,
              background: groupColorVar(cat.groupId),
              flexShrink: 0,
            }}
          />
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
              <span style={{ fontSize: 13.5, fontWeight: 600 }}>{cat.name}</span>
              <Tag text={isSafe ? "Safe" : "Review"} color={isSafe ? "var(--safe)" : "var(--review)"} />
              <span className="mono" style={{ fontSize: 11, color: "var(--text-3)" }}>
                {cat.itemCount} items
              </span>
            </div>
            <div style={{ fontSize: 11.5, color: "var(--text-2)", marginTop: 2 }}>
              {cat.description}
            </div>
          </div>
          <span className="mono" style={{ fontSize: 13.5, fontWeight: 600 }}>
            {formatBytes(cat.totalSize)}
          </span>
          <span style={{ color: "var(--text-3)", display: "flex" }}>
            {isOpen ? <ChevronDown size={15} /> : <ChevronRight size={15} />}
          </span>
        </div>

        {isOpen && cat.items.length > 0 && (
          <div style={{ borderTop: "1px solid var(--line)", padding: "6px 0" }}>
            {cat.items.map((item) => {
              const checked = selectedPaths.has(item.path);
              return (
                <div
                  key={item.path}
                  style={{
                    display: "flex",
                    alignItems: "center",
                    gap: 10,
                    padding: "7px 16px 7px 38px",
                    fontSize: 12.5,
                  }}
                >
                  <Check
                    on={checked}
                    color={isSafe ? "var(--safe)" : "var(--review)"}
                    onChange={() => toggleItem(item.path)}
                  />
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div
                      style={{
                        fontWeight: 500,
                        overflow: "hidden",
                        textOverflow: "ellipsis",
                        whiteSpace: "nowrap",
                      }}
                    >
                      {item.name}
                    </div>
                    <div
                      className="mono"
                      style={{
                        fontSize: 10.5,
                        color: "var(--text-3)",
                        overflow: "hidden",
                        textOverflow: "ellipsis",
                        whiteSpace: "nowrap",
                      }}
                    >
                      {shortPath(item.path, homeDir)} · {relativeTime(item.modifiedAt)}
                    </div>
                  </div>
                  <span className="mono" style={{ fontSize: 12, color: "var(--text-2)" }}>
                    {formatBytes(item.size)}
                  </span>
                  <button
                    className="btn btn-sm btn-icon"
                    title="Show in Explorer"
                    onClick={() => api.revealPath(item.path)}
                  >
                    <FolderOpen size={12} />
                  </button>
                  <button
                    className="btn btn-sm btn-icon"
                    title="Never Touch This"
                    onClick={() => onNeverTouch(item.path)}
                  >
                    <ShieldBan size={12} />
                  </button>
                </div>
              );
            })}
          </div>
        )}
      </div>
    );
  };

  return (
    <div style={{ display: "flex", flexDirection: "column", height: "100%", minHeight: 0 }}>
      <div className="screen-scroll">
        <div className="screen-inner">
          {/* Storage Breakdown Hero Card */}
          <div className="card card-lg" style={{ display: "flex", flexDirection: "column", gap: 16 }}>
            <div style={{ display: "flex", alignItems: "center", gap: 18 }}>
              <StorageRing fraction={usedFraction} tint={ringTint} />

              <div style={{ display: "flex", flexDirection: "column", gap: 6 }}>
                <div style={{ display: "flex", alignItems: "baseline", gap: 8 }}>
                  <span className="mono" style={{ fontSize: 26, fontWeight: 700, letterSpacing: -0.5 }}>
                    {disk ? formatBytes(disk.used) : "—"}
                  </span>
                  <span style={{ fontSize: 13, color: "var(--text-2)" }}>
                    of {disk ? formatBytes(disk.total) : "—"} {measuring ? "measuring" : "used"}
                  </span>
                </div>

                <div style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap" }}>
                  <span className="metric-badge">
                    <HardDrive size={11} style={{ color: "var(--safe)" }} />
                    <span style={{ color: "var(--text-2)" }}>Available</span>
                    <span className="mono" style={{ fontWeight: 600 }}>
                      {disk ? formatBytes(disk.free) : "—"}
                    </span>
                  </span>
                  <span className="metric-badge">
                    <Sparkles size={11} style={{ color: "var(--accent)" }} />
                    <span style={{ color: "var(--text-2)" }}>Safe to clear</span>
                    <span className="mono" style={{ fontWeight: 600 }}>
                      {formatBytes(safeTotal)}
                    </span>
                  </span>
                </div>
              </div>

              <div style={{ marginLeft: "auto", display: "flex", gap: 8 }}>
                {safeTotal > 0 && (
                  <button className="btn" onClick={selectAllSafe} disabled={busy || scanning}>
                    <Sparkles size={12.5} style={{ color: "var(--accent)" }} />
                    Select Safe
                  </button>
                )}
                <button className="btn" onClick={onRescan} disabled={measuring || scanning || busy}>
                  <RefreshCw size={12.5} />
                  {measuring || scanning ? "Scanning…" : "Rescan"}
                </button>
              </div>
            </div>

            {/* Hover status line */}
            <div style={{ display: "flex", alignItems: "center", gap: 7, height: 18, fontSize: 12 }}>
              {measuring ? (
                <>
                  <span className="spinner" style={{ width: 12, height: 12 }} />
                  <span style={{ fontWeight: 500 }}>Calculating disk breakdown…</span>
                </>
              ) : hoveredGroup ? (
                <>
                  <span
                    style={{
                      width: 8,
                      height: 8,
                      borderRadius: 999,
                      background: groupColorVar(hoveredGroup.id),
                    }}
                  />
                  <span style={{ fontWeight: 600 }}>{hoveredGroup.name}</span>
                  <span className="mono" style={{ color: "var(--text-2)" }}>
                    {hoveredGroup.partial ? "≥ " : ""}
                    {formatBytes(hoveredGroup.bytes)}
                  </span>
                  <span style={{ color: "var(--text-3)" }}>· {hoveredGroup.blurb}</span>
                </>
              ) : (
                <span style={{ color: "var(--text-3)", fontSize: 11.5 }}>
                  Hover or click any segment below to inspect what’s taking up space.
                </span>
              )}
            </div>

            <StorageBar
              slices={slices}
              capacity={disk?.total ?? 1}
              hovered={hoveredSlice}
              scanning={measuring}
              onHover={setHoveredSlice}
              onSelect={(s) => {
                if (s.paths[0]) onOpenFolderInMap(s.paths[0]);
              }}
            />

            {/* 3-Column Category Legend Grid */}
            <div
              style={{
                display: "grid",
                gridTemplateColumns: "repeat(3, minmax(0, 1fr))",
                gap: "4px 8px",
                margin: "0 -7px",
              }}
            >
              {slices.map((s) => {
                const isHov = hoveredSlice === s.id;
                return (
                  <button
                    key={s.id}
                    type="button"
                    onMouseEnter={() => setHoveredSlice(s.id)}
                    onMouseLeave={() => setHoveredSlice((prev) => (prev === s.id ? null : prev))}
                    onClick={() => {
                      if (s.paths[0]) onOpenFolderInMap(s.paths[0]);
                    }}
                    style={{
                      display: "flex",
                      alignItems: "center",
                      gap: 7,
                      padding: "5.5px 7px",
                      borderRadius: 8,
                      border: "none",
                      background: isHov ? "var(--card-hi)" : "transparent",
                      color: "var(--text-1)",
                      cursor: s.paths[0] ? "pointer" : "default",
                      fontFamily: "var(--font-ui)",
                      fontSize: 12.5,
                    }}
                  >
                    <span
                      style={{
                        width: 8,
                        height: 8,
                        borderRadius: 999,
                        background: groupColorVar(s.id),
                        flexShrink: 0,
                      }}
                    />
                    <span
                      style={{
                        fontWeight: isHov ? 500 : 400,
                        overflow: "hidden",
                        textOverflow: "ellipsis",
                        whiteSpace: "nowrap",
                      }}
                    >
                      {s.name}
                    </span>
                    <span className="mono" style={{ marginLeft: "auto", fontSize: 11.5, color: "var(--text-2)" }}>
                      {s.partial && s.bytes === 0 ? "—" : `${s.partial ? "≥ " : ""}${formatBytes(s.bytes)}`}
                    </span>
                    <ChevronRight
                      size={11}
                      style={{ color: isHov ? groupColorVar(s.id) : "var(--text-3)", flexShrink: 0 }}
                    />
                  </button>
                );
              })}
            </div>
          </div>

          {scanning ? (
            <Working status="Scanning caches, build folders, and installers…" />
          ) : (
            <>
              <SectionLabel title="Safe to Clean" value={formatBytes(safeTotal)} />
              <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                {safeCategories.map(renderCategory)}
              </div>

              <SectionLabel
                title="Review Before Removing"
                value={formatBytes(reviewCategories.reduce((a, b) => a + b.totalSize, 0))}
              />
              <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
                {reviewCategories.map(renderCategory)}
              </div>
            </>
          )}
        </div>
      </div>

      {/* Pinned Selection Action Bar */}
      {selectedEntries.length > 0 && (
        <div className="selection-bar">
          <div className="selection-bar-inner">
            <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
              <span className="mono" style={{ fontSize: 15, fontWeight: 700 }}>
                {formatBytes(selectedBytes)}
              </span>
              <span style={{ fontSize: 12.5, color: "var(--text-2)" }}>
                {selectedEntries.length} selected · moves to Recycle Bin
              </span>
              <button className="btn btn-sm" onClick={() => setSelectedPaths(new Set())}>
                Clear
              </button>
            </div>

            <HoldButton
              title={`Hold to move ${formatBytes(selectedBytes)}`}
              disabled={busy}
              onConfirm={async () => {
                await onTrash(selectedEntries, "Clean Up");
                setSelectedPaths(new Set());
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}
