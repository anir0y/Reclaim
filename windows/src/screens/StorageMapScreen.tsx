import { useEffect, useMemo, useState } from "react";
import {
  ChevronLeft,
  ChevronRight,
  CircleDot,
  Folder,
  FolderOpen,
  Home,
  LayoutGrid,
  RefreshCw,
  ShieldBan,
  Trash2,
} from "lucide-react";
import { EmptyCard, HoldButton, Tag, Working } from "../components/Design";
import { api, formatBytes, relativeTime } from "../lib/tauri";
import type { FolderEntry } from "../types";

const PALETTE = [
  "#0d9488",
  "#2563eb",
  "#7c3aed",
  "#0284c7",
  "#16a34a",
  "#d97706",
  "#db2777",
  "#0891b2",
  "#ea580c",
  "#64748b",
];

interface RectItem {
  entry: FolderEntry;
  x: number;
  y: number;
  w: number;
  h: number;
  color: string;
}

function layoutTreemap(entries: FolderEntry[], width: number, height: number): RectItem[] {
  const valid = entries.filter((e) => e.size > 0).slice(0, 36);
  const total = valid.reduce((a, b) => a + b.size, 0);
  if (total <= 0 || width <= 0 || height <= 0) return [];

  const rects: RectItem[] = [];
  let x = 0;
  let y = 0;
  let w = width;
  let h = height;
  let remaining = total;

  // Clean slice-and-dice squarified approximation in alternating strips
  let i = 0;
  while (i < valid.length && w > 4 && h > 4) {
    const horizontal = w >= h;
    const stripTarget = remaining * 0.35;
    const strip: FolderEntry[] = [];
    let stripSum = 0;
    while (i < valid.length && (strip.length === 0 || stripSum < stripTarget)) {
      strip.push(valid[i]);
      stripSum += valid[i].size;
      i++;
      if (strip.length >= 6) break;
    }

    const ratio = stripSum / remaining;
    if (horizontal) {
      const sw = w * ratio;
      let cy = y;
      for (const item of strip) {
        const sh = (item.size / stripSum) * h;
        rects.push({
          entry: item,
          x,
          y: cy,
          w: sw,
          h: sh,
          color: PALETTE[rects.length % PALETTE.length],
        });
        cy += sh;
      }
      x += sw;
      w -= sw;
    } else {
      const sh = h * ratio;
      let cx = x;
      for (const item of strip) {
        const sw = (item.size / stripSum) * w;
        rects.push({
          entry: item,
          x: cx,
          y,
          w: sw,
          h: sh,
          color: PALETTE[rects.length % PALETTE.length],
        });
        cx += sw;
      }
      y += sh;
      h -= sh;
    }
    remaining -= stripSum;
  }

  return rects;
}

function describeArc(
  cx: number,
  cy: number,
  rInner: number,
  rOuter: number,
  startAngle: number,
  endAngle: number,
): string {
  const polar = (r: number, a: number) => ({
    x: cx + r * Math.cos(a),
    y: cy + r * Math.sin(a),
  });
  const largeArc = endAngle - startAngle > Math.PI ? 1 : 0;
  const p1 = polar(rOuter, startAngle);
  const p2 = polar(rOuter, endAngle);
  const p3 = polar(rInner, endAngle);
  const p4 = polar(rInner, startAngle);
  return [
    `M ${p1.x} ${p1.y}`,
    `A ${rOuter} ${rOuter} 0 ${largeArc} 1 ${p2.x} ${p2.y}`,
    `L ${p3.x} ${p3.y}`,
    `A ${rInner} ${rInner} 0 ${largeArc} 0 ${p4.x} ${p4.y}`,
    "Z",
  ].join(" ");
}

export function StorageMapScreen({
  homeDir,
  initialPath,
  busy,
  onTrash,
  onNeverTouch,
}: {
  homeDir: string;
  initialPath: string | null;
  busy: boolean;
  onTrash: (items: [string, number][], source: string) => Promise<void>;
  onNeverTouch: (path: string) => Promise<void>;
}) {
  const [mode, setMode] = useState<"treemap" | "sunburst">("treemap");
  const [stack, setStack] = useState<string[]>([initialPath || homeDir]);
  const [entries, setEntries] = useState<FolderEntry[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [hovered, setHovered] = useState<FolderEntry | null>(null);
  const [pendingTrash, setPendingTrash] = useState<FolderEntry | null>(null);
  const [filter, setFilter] = useState("");
  const [revision, setRevision] = useState(0);

  useEffect(() => {
    if (initialPath) {
      setStack(initialPath === homeDir ? [homeDir] : [homeDir, initialPath]);
    }
  }, [initialPath, homeDir]);

  const current = stack[stack.length - 1] || homeDir;

  useEffect(() => {
    if (!current) return;
    let cancelled = false;
    setLoading(true);
    setError(null);
    api
      .scanFolder(current)
      .then((res) => {
        if (!cancelled) {
          setEntries(res);
          setLoading(false);
        }
      })
      .catch((e) => {
        if (!cancelled) {
          setError(String(e));
          setLoading(false);
        }
      });
    return () => {
      cancelled = true;
    };
  }, [current, revision]);

  const filtered = useMemo(() => {
    const q = filter.trim().toLowerCase();
    return q ? entries.filter((e) => e.name.toLowerCase().includes(q)) : entries;
  }, [entries, filter]);

  const totalSize = useMemo(
    () => filtered.reduce((acc, e) => acc + e.size, 0),
    [filtered],
  );

  const treemapRects = useMemo(() => layoutTreemap(filtered, 960, 400), [filtered]);

  const sunburstArcs = useMemo(() => {
    const top = filtered.filter((e) => e.size > 0).slice(0, 20);
    const sum = top.reduce((a, b) => a + b.size, 0);
    if (sum <= 0) return [];
    let angle = -Math.PI / 2;
    return top.map((entry, idx) => {
      const span = Math.max(0.03, (entry.size / sum) * Math.PI * 2);
      const start = angle;
      const end = Math.min(-Math.PI / 2 + Math.PI * 2 - 0.002, angle + span);
      angle += span;
      return {
        entry,
        path: describeArc(200, 200, 74, 178, start, end - 0.008),
        color: PALETTE[idx % PALETTE.length],
      };
    });
  }, [filtered]);

  const openEntry = (e: FolderEntry) => {
    if (e.isDir) {
      setHovered(null);
      setStack((prev) => [...prev, e.path]);
    }
  };

  return (
    <div className="screen-scroll">
      <div className="screen-inner">
        {/* Toolbar matching StorageMapView.swift */}
        <div style={{ display: "flex", alignItems: "center", gap: 10, flexWrap: "wrap" }}>
          <button
            className="btn btn-icon"
            disabled={stack.length <= 1}
            onClick={() => setStack((s) => s.slice(0, -1))}
            title="Parent folder"
          >
            <ChevronLeft size={14} />
          </button>

          <div style={{ display: "flex", alignItems: "center", gap: 4, flex: 1, minWidth: 160, overflowX: "auto" }}>
            {stack.map((p, idx) => {
              const isLast = idx === stack.length - 1;
              const seg = idx === 0 ? "Home" : p.split(/[\\/]/).filter(Boolean).pop() || p;
              return (
                <div key={`${p}-${idx}`} style={{ display: "flex", alignItems: "center", gap: 4 }}>
                  {idx > 0 && <ChevronRight size={11} style={{ color: "var(--text-3)" }} />}
                  <button
                    type="button"
                    onClick={() => setStack((s) => s.slice(0, idx + 1))}
                    style={{
                      display: "inline-flex",
                      alignItems: "center",
                      gap: 5,
                      padding: "4px 8px",
                      borderRadius: 6,
                      border: isLast ? "1px solid var(--line)" : "1px solid transparent",
                      background: isLast ? "var(--card)" : "transparent",
                      color: isLast ? "var(--text-1)" : "var(--text-2)",
                      fontWeight: isLast ? 600 : 400,
                      fontSize: 12.5,
                      cursor: "pointer",
                      fontFamily: "var(--font-ui)",
                    }}
                  >
                    {idx === 0 && <Home size={11} style={{ color: isLast ? "var(--accent)" : "var(--text-2)" }} />}
                    <span>{seg}</span>
                  </button>
                </div>
              );
            })}
          </div>

          <input
            type="text"
            placeholder="Filter items…"
            value={filter}
            onChange={(e) => setFilter(e.target.value)}
            style={{
              height: 30,
              padding: "0 10px",
              borderRadius: 8,
              border: "1px solid var(--line)",
              background: "var(--card)",
              color: "var(--text-1)",
              fontSize: 12,
              width: 150,
            }}
          />

          <span
            className="mono"
            style={{
              fontSize: 12.5,
              fontWeight: 600,
              padding: "4px 10px",
              borderRadius: 999,
              background: "var(--card)",
              border: "1px solid var(--line)",
            }}
          >
            {formatBytes(totalSize)}
          </span>

          <div className="segmented">
            <button
              className={mode === "treemap" ? "active" : ""}
              onClick={() => setMode("treemap")}
            >
              <LayoutGrid size={12} />
              Treemap
            </button>
            <button
              className={mode === "sunburst" ? "active" : ""}
              onClick={() => setMode("sunburst")}
            >
              <CircleDot size={12} />
              Sunburst
            </button>
          </div>

          <button
            className="btn btn-icon"
            title="Show in Explorer"
            onClick={() => api.revealPath(current)}
          >
            <FolderOpen size={14} />
          </button>

          <button
            className="btn btn-icon"
            title="Rescan folder"
            disabled={loading}
            onClick={() => setRevision((r) => r + 1)}
          >
            <RefreshCw size={14} />
          </button>
        </div>

        {/* Pending trash confirmation banner */}
        {pendingTrash && (
          <div
            className="card"
            style={{
              display: "flex",
              alignItems: "center",
              justifyContent: "space-between",
              gap: 12,
              padding: "12px 16px",
              borderColor: "rgba(220, 38, 38, 0.35)",
            }}
          >
            <div style={{ fontSize: 13 }}>
              Move <strong>{pendingTrash.name}</strong>{" "}
              <span className="mono" style={{ color: "var(--text-2)" }}>
                ({formatBytes(pendingTrash.size)})
              </span>{" "}
              to Recycle Bin?
            </div>
            <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
              <button className="btn btn-sm" onClick={() => setPendingTrash(null)}>
                Cancel
              </button>
              <HoldButton
                title="Hold to move to Recycle Bin"
                width={220}
                disabled={busy}
                onConfirm={async () => {
                  const target = pendingTrash;
                  setPendingTrash(null);
                  await onTrash([[target.path, target.size]], "Storage Map");
                  setRevision((r) => r + 1);
                }}
              />
            </div>
          </div>
        )}

        {loading ? (
          <Working status={`Measuring ${current}…`} />
        ) : error ? (
          <EmptyCard icon={<Folder size={28} />} title="Could not read folder" subtitle={error} />
        ) : filtered.length === 0 ? (
          <EmptyCard icon={<Folder size={28} />} title="No items with a known size" />
        ) : (
          <>
            {/* Interactive Chart Card */}
            <div className="card" style={{ padding: 14, display: "flex", flexDirection: "column", gap: 10 }}>
              <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", height: 22 }}>
                {hovered ? (
                  <div style={{ display: "flex", alignItems: "center", gap: 8, fontSize: 12.5 }}>
                    <strong>{hovered.name}</strong>
                    <span className="mono" style={{ color: "var(--accent)", fontWeight: 600 }}>
                      {formatBytes(hovered.size)}
                    </span>
                    {hovered.isStale && <Tag text="1y+ stale" color="var(--review)" />}
                    <span style={{ color: "var(--text-3)", fontSize: 11.5 }}>
                      · Modified {relativeTime(hovered.modifiedAt)}
                      {hovered.isDir ? " · Click to open" : ""}
                    </span>
                  </div>
                ) : (
                  <span style={{ fontSize: 12, color: "var(--text-3)" }}>
                    Hover any tile to inspect · Click folders to drill down
                  </span>
                )}
              </div>

              {mode === "treemap" ? (
                <svg
                  viewBox="0 0 960 400"
                  style={{ width: "100%", height: 390, borderRadius: 10, overflow: "hidden" }}
                >
                  {treemapRects.map((r) => {
                    const isHov = hovered?.path === r.entry.path;
                    const showLabel = r.w > 78 && r.h > 34;
                    return (
                      <g
                        key={r.entry.path}
                        style={{ cursor: r.entry.isDir ? "pointer" : "default" }}
                        onMouseEnter={() => setHovered(r.entry)}
                        onMouseLeave={() => setHovered(null)}
                        onClick={() => openEntry(r.entry)}
                      >
                        <rect
                          x={r.x + 1.5}
                          y={r.y + 1.5}
                          width={Math.max(1, r.w - 3)}
                          height={Math.max(1, r.h - 3)}
                          rx={6}
                          fill={r.color}
                          fillOpacity={isHov ? 0.94 : 0.78}
                          stroke={isHov ? "#ffffff" : "var(--card)"}
                          strokeWidth={isHov ? 2 : 1}
                        />
                        {showLabel && (
                          <>
                            <text
                              x={r.x + 10}
                              y={r.y + 20}
                              fill="#ffffff"
                              fontSize="12"
                              fontWeight="600"
                              style={{ pointerEvents: "none" }}
                            >
                              {r.entry.name.slice(0, Math.floor(r.w / 7.5))}
                            </text>
                            <text
                              x={r.x + 10}
                              y={r.y + 35}
                              fill="rgba(255,255,255,0.88)"
                              fontSize="10.5"
                              fontFamily="var(--font-mono)"
                              style={{ pointerEvents: "none" }}
                            >
                              {formatBytes(r.entry.size)}
                              {r.entry.isStale ? " · 1y+" : ""}
                            </text>
                          </>
                        )}
                      </g>
                    );
                  })}
                </svg>
              ) : (
                <div style={{ display: "flex", alignItems: "center", justifyContent: "center", gap: 36, padding: "12px 0" }}>
                  <svg width="380" height="380" viewBox="0 0 400 400">
                    {sunburstArcs.map((a) => {
                      const isHov = hovered?.path === a.entry.path;
                      return (
                        <path
                          key={a.entry.path}
                          d={a.path}
                          fill={a.color}
                          fillOpacity={isHov ? 1 : 0.82}
                          stroke="var(--card)"
                          strokeWidth={1.5}
                          style={{ cursor: a.entry.isDir ? "pointer" : "default" }}
                          onMouseEnter={() => setHovered(a.entry)}
                          onMouseLeave={() => setHovered(null)}
                          onClick={() => openEntry(a.entry)}
                        />
                      );
                    })}
                    <text
                      x="200"
                      y="194"
                      textAnchor="middle"
                      fill="var(--text-1)"
                      fontSize="15"
                      fontWeight="700"
                      fontFamily="var(--font-mono)"
                    >
                      {formatBytes(hovered ? hovered.size : totalSize)}
                    </text>
                    <text
                      x="200"
                      y="214"
                      textAnchor="middle"
                      fill="var(--text-2)"
                      fontSize="11.5"
                    >
                      {(hovered ? hovered.name : "Total").slice(0, 18)}
                    </text>
                  </svg>
                </div>
              )}
            </div>

            {/* Detailed Folder List */}
            <div className="card" style={{ padding: 0, overflow: "hidden" }}>
              {filtered.slice(0, 40).map((e, i) => (
                <div
                  key={e.path}
                  onMouseEnter={() => setHovered(e)}
                  onMouseLeave={() => setHovered(null)}
                  style={{
                    display: "flex",
                    alignItems: "center",
                    gap: 10,
                    padding: "9px 16px",
                    borderTop: i === 0 ? "none" : "1px solid var(--line)",
                    background: hovered?.path === e.path ? "var(--card-hi)" : "transparent",
                  }}
                >
                  <span
                    style={{
                      width: 8,
                      height: 8,
                      borderRadius: 999,
                      background: PALETTE[i % PALETTE.length],
                      flexShrink: 0,
                    }}
                  />
                  <button
                    type="button"
                    onClick={() => openEntry(e)}
                    style={{
                      flex: 1,
                      minWidth: 0,
                      textAlign: "left",
                      background: "transparent",
                      border: "none",
                      color: "var(--text-1)",
                      cursor: e.isDir ? "pointer" : "default",
                      fontFamily: "var(--font-ui)",
                      fontSize: 13,
                      fontWeight: e.isDir ? 600 : 400,
                      display: "flex",
                      alignItems: "center",
                      gap: 7,
                    }}
                  >
                    <span style={{ overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
                      {e.name}
                    </span>
                    {e.isStale && <Tag text="1y+" color="var(--review)" />}
                    {e.isProtected && <Tag text="Protected" color="var(--text-2)" />}
                  </button>
                  <span className="mono" style={{ fontSize: 11.5, color: "var(--text-3)" }}>
                    {relativeTime(e.modifiedAt)}
                  </span>
                  <span className="mono" style={{ fontSize: 12.5, fontWeight: 600, minWidth: 74, textAlign: "right" }}>
                    {formatBytes(e.size)}
                  </span>
                  <button
                    className="btn btn-sm btn-icon"
                    title="Show in Explorer"
                    onClick={() => api.revealPath(e.path)}
                  >
                    <FolderOpen size={12} />
                  </button>
                  <button
                    className="btn btn-sm btn-icon"
                    title="Never Touch This"
                    onClick={() => onNeverTouch(e.path)}
                  >
                    <ShieldBan size={12} />
                  </button>
                  <button
                    className="btn btn-sm btn-icon btn-destructive"
                    title="Move to Recycle Bin"
                    disabled={e.isProtected || busy}
                    onClick={() => setPendingTrash(e)}
                  >
                    <Trash2 size={12} />
                  </button>
                </div>
              ))}
            </div>
          </>
        )}
      </div>
    </div>
  );
}
