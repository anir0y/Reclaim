import { useMemo, useState } from "react";
import { Copy, FolderOpen, HardDrive, RefreshCw, ShieldBan } from "lucide-react";
import { Check, EmptyCard, HoldButton, Tag, Working } from "../components/Design";
import { api, formatBytes, relativeTime, shortPath } from "../lib/tauri";
import type { DuplicateGroup, LargeFile } from "../types";

export function LargeFilesScreen({
  homeDir,
  files,
  scanned,
  scanning,
  thresholdMb,
  busy,
  onScan,
  onTrash,
  onNeverTouch,
}: {
  homeDir: string;
  files: LargeFile[];
  scanned: boolean;
  scanning: boolean;
  thresholdMb: number;
  busy: boolean;
  onScan: () => void;
  onTrash: (items: [string, number][], source: string) => Promise<void>;
  onNeverTouch: (path: string) => Promise<void>;
}) {
  const [selected, setSelected] = useState<Set<string>>(new Set());

  const selectedEntries = useMemo(
    () =>
      files
        .filter((f) => selected.has(f.path))
        .map((f) => [f.path, f.size] as [string, number]),
    [files, selected],
  );
  const selectedBytes = selectedEntries.reduce((a, [, b]) => a + b, 0);

  return (
    <div style={{ display: "flex", flexDirection: "column", height: "100%", minHeight: 0 }}>
      <div className="screen-scroll">
        <div className="screen-inner">
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
            <span style={{ fontSize: 12.5, color: "var(--text-2)" }}>
              Threshold: <strong className="mono">{thresholdMb} MB</strong> (adjustable in Settings)
            </span>
            <button className="btn" onClick={onScan} disabled={scanning || busy}>
              <RefreshCw size={12.5} />
              {scanning ? "Scanning…" : scanned ? "Rescan" : "Scan Large Files"}
            </button>
          </div>

          {scanning ? (
            <Working status={`Scanning for files over ${thresholdMb} MB…`} />
          ) : !scanned ? (
            <EmptyCard
              icon={<HardDrive size={28} />}
              title="Find files taking up the most space"
              subtitle={`Scans your user folder for individual files larger than ${thresholdMb} MB.`}
              actionLabel="Scan Now"
              onAction={onScan}
            />
          ) : files.length === 0 ? (
            <EmptyCard
              icon={<HardDrive size={28} />}
              title={`No files over ${thresholdMb} MB found`}
            />
          ) : (
            <div className="card" style={{ padding: 0, overflow: "hidden" }}>
              {files.map((f, idx) => (
                <div
                  key={f.path}
                  style={{
                    display: "flex",
                    alignItems: "center",
                    gap: 11,
                    padding: "10px 16px",
                    borderTop: idx === 0 ? "none" : "1px solid var(--line)",
                  }}
                >
                  <Check
                    on={selected.has(f.path)}
                    onChange={() => {
                      const next = new Set(selected);
                      if (next.has(f.path)) next.delete(f.path);
                      else next.add(f.path);
                      setSelected(next);
                    }}
                  />
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={{ display: "flex", alignItems: "center", gap: 7 }}>
                      <span
                        style={{
                          fontSize: 13,
                          fontWeight: 600,
                          overflow: "hidden",
                          textOverflow: "ellipsis",
                          whiteSpace: "nowrap",
                        }}
                      >
                        {f.name}
                      </span>
                      {f.extension && <Tag text={f.extension} color="var(--group-apps)" />}
                    </div>
                    <div
                      className="mono"
                      style={{
                        fontSize: 11,
                        color: "var(--text-3)",
                        overflow: "hidden",
                        textOverflow: "ellipsis",
                        whiteSpace: "nowrap",
                      }}
                    >
                      {shortPath(f.parent, homeDir)} · {relativeTime(f.modifiedAt)}
                    </div>
                  </div>
                  <span className="mono" style={{ fontSize: 13, fontWeight: 600 }}>
                    {formatBytes(f.size)}
                  </span>
                  <button
                    className="btn btn-sm btn-icon"
                    title="Show in Explorer"
                    onClick={() => api.revealPath(f.path)}
                  >
                    <FolderOpen size={12} />
                  </button>
                  <button
                    className="btn btn-sm btn-icon"
                    title="Never Touch This"
                    onClick={() => onNeverTouch(f.path)}
                  >
                    <ShieldBan size={12} />
                  </button>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {selectedEntries.length > 0 && (
        <div className="selection-bar">
          <div className="selection-bar-inner">
            <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
              <span className="mono" style={{ fontSize: 15, fontWeight: 700 }}>
                {formatBytes(selectedBytes)}
              </span>
              <span style={{ fontSize: 12.5, color: "var(--text-2)" }}>
                {selectedEntries.length} selected
              </span>
              <button className="btn btn-sm" onClick={() => setSelected(new Set())}>
                Clear
              </button>
            </div>
            <HoldButton
              title={`Hold to move ${formatBytes(selectedBytes)}`}
              disabled={busy}
              onConfirm={async () => {
                await onTrash(selectedEntries, "Large Files");
                setSelected(new Set());
                onScan();
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}

export function DuplicatesScreen({
  homeDir,
  groups,
  scanned,
  scanning,
  busy,
  onScan,
  onTrash,
}: {
  homeDir: string;
  groups: DuplicateGroup[];
  scanned: boolean;
  scanning: boolean;
  busy: boolean;
  onScan: () => void;
  onTrash: (items: [string, number][], source: string) => Promise<void>;
}) {
  const [selected, setSelected] = useState<Set<string>>(new Set());

  const selectAllCopies = () => {
    const next = new Set<string>();
    for (const g of groups) {
      for (const f of g.files) {
        if (!f.isOriginal) next.add(f.path);
      }
    }
    setSelected(next);
  };

  const selectedEntries = useMemo(() => {
    const out: [string, number][] = [];
    for (const g of groups) {
      for (const f of g.files) {
        if (selected.has(f.path)) out.push([f.path, g.size]);
      }
    }
    return out;
  }, [groups, selected]);
  const selectedBytes = selectedEntries.reduce((a, [, b]) => a + b, 0);

  return (
    <div style={{ display: "flex", flexDirection: "column", height: "100%", minHeight: 0 }}>
      <div className="screen-scroll">
        <div className="screen-inner">
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
            <span style={{ fontSize: 12.5, color: "var(--text-2)" }}>
              SHA-256 verified duplicates (≥ 1 MB) · Oldest copy is protected as Original
            </span>
            <div style={{ display: "flex", gap: 8 }}>
              {groups.length > 0 && (
                <button className="btn" onClick={selectAllCopies}>
                  Select Duplicate Copies
                </button>
              )}
              <button className="btn" onClick={onScan} disabled={scanning || busy}>
                <RefreshCw size={12.5} />
                {scanning ? "Hashing…" : scanned ? "Rescan" : "Find Duplicates"}
              </button>
            </div>
          </div>

          {scanning ? (
            <Working status="Comparing file sizes and SHA-256 digests…" />
          ) : !scanned ? (
            <EmptyCard
              icon={<Copy size={28} />}
              title="Find byte-for-byte duplicate files"
              subtitle="Checks Downloads, Documents, Desktop, Pictures, and Videos while protecting originals."
              actionLabel="Scan for Duplicates"
              onAction={onScan}
            />
          ) : groups.length === 0 ? (
            <EmptyCard icon={<Copy size={28} />} title="No duplicate files found" />
          ) : (
            <div style={{ display: "flex", flexDirection: "column", gap: 12 }}>
              {groups.map((g) => (
                <div key={g.hash} className="card" style={{ padding: 0, overflow: "hidden" }}>
                  <div
                    style={{
                      display: "flex",
                      justifyContent: "space-between",
                      alignItems: "center",
                      padding: "10px 16px",
                      background: "var(--card-hi)",
                      fontSize: 12,
                    }}
                  >
                    <span style={{ fontWeight: 600 }}>
                      {g.files.length} identical copies · {formatBytes(g.size)} each
                    </span>
                    <span className="mono" style={{ color: "var(--review)", fontWeight: 600 }}>
                      {formatBytes(g.wastedBytes)} reclaimable
                    </span>
                  </div>
                  {g.files.map((f) => (
                    <div
                      key={f.path}
                      style={{
                        display: "flex",
                        alignItems: "center",
                        gap: 10,
                        padding: "9px 16px",
                        borderTop: "1px solid var(--line)",
                      }}
                    >
                      {f.isOriginal ? (
                        <span style={{ width: 16 }} />
                      ) : (
                        <Check
                          on={selected.has(f.path)}
                          color="var(--review)"
                          onChange={() => {
                            const next = new Set(selected);
                            if (next.has(f.path)) next.delete(f.path);
                            else next.add(f.path);
                            setSelected(next);
                          }}
                        />
                      )}
                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ display: "flex", alignItems: "center", gap: 7 }}>
                          <span style={{ fontSize: 13, fontWeight: 500 }}>{f.name}</span>
                          {f.isOriginal && <Tag text="Original" color="var(--safe)" />}
                        </div>
                        <div className="mono" style={{ fontSize: 11, color: "var(--text-3)" }}>
                          {shortPath(f.path, homeDir)} · {relativeTime(f.modifiedAt)}
                        </div>
                      </div>
                      <button
                        className="btn btn-sm btn-icon"
                        title="Show in Explorer"
                        onClick={() => api.revealPath(f.path)}
                      >
                        <FolderOpen size={12} />
                      </button>
                    </div>
                  ))}
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {selectedEntries.length > 0 && (
        <div className="selection-bar">
          <div className="selection-bar-inner">
            <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
              <span className="mono" style={{ fontSize: 15, fontWeight: 700 }}>
                {formatBytes(selectedBytes)}
              </span>
              <span style={{ fontSize: 12.5, color: "var(--text-2)" }}>
                {selectedEntries.length} duplicate copies selected
              </span>
              <button className="btn btn-sm" onClick={() => setSelected(new Set())}>
                Clear
              </button>
            </div>
            <HoldButton
              title={`Hold to move ${formatBytes(selectedBytes)}`}
              disabled={busy}
              onConfirm={async () => {
                await onTrash(selectedEntries, "Duplicates");
                setSelected(new Set());
                onScan();
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}
