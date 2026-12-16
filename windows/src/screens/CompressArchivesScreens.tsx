import { useState } from "react";
import {
  Archive,
  CheckCircle2,
  FileArchive,
  FolderOpen,
  ShieldCheck,
  Trash2,
  XCircle,
} from "lucide-react";
import { EmptyCard, SectionLabel, Tag } from "../components/Design";
import { api, formatBytes, relativeTime, shortPath } from "../lib/tauri";
import type { ArchiveRecord, SevenZipStatus } from "../types";

export function CompressScreen({
  sevenZip,
  busy,
  onCreated,
  onNotify,
}: {
  sevenZip: SevenZipStatus | null;
  busy: boolean;
  onCreated: (rec: ArchiveRecord) => void;
  onNotify: (msg: string, isError?: boolean) => void;
}) {
  const [sourcePath, setSourcePath] = useState("");
  const [destinationDir, setDestinationDir] = useState("");
  const [level, setLevel] = useState<number>(5);
  const [verify, setVerify] = useState(true);
  const [working, setWorking] = useState(false);

  const runCompress = async () => {
    const trimmed = sourcePath.trim();
    if (!trimmed) return;
    setWorking(true);
    try {
      const rec = await api.compressPath({
        sourcePath: trimmed,
        destinationDir: destinationDir.trim() || null,
        level,
        verify,
      });
      onCreated(rec);
      const savedPct =
        rec.originalSize > 0
          ? Math.max(0, Math.round((1 - rec.archiveSize / rec.originalSize) * 100))
          : 0;
      onNotify(
        `Created ${rec.sourceName}.7z (${formatBytes(rec.archiveSize)}, ${savedPct}% smaller)`,
      );
      setSourcePath("");
    } catch (e) {
      onNotify(String(e), true);
    } finally {
      setWorking(false);
    }
  };

  return (
    <div className="screen-scroll">
      <div className="screen-inner" style={{ maxWidth: 820 }}>
        {/* 7-Zip Status Banner */}
        <div
          className="card"
          style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12 }}
        >
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            {sevenZip?.available ? (
              <CheckCircle2 size={18} style={{ color: "var(--safe)" }} />
            ) : (
              <XCircle size={18} style={{ color: "var(--review)" }} />
            )}
            <div>
              <div style={{ fontSize: 13.5, fontWeight: 600 }}>
                {sevenZip?.available ? "7-Zip Ready" : "7-Zip Not Detected"}
              </div>
              <div className="mono" style={{ fontSize: 11, color: "var(--text-2)" }}>
                {sevenZip?.available
                  ? sevenZip.version || sevenZip.path
                  : "Install with: winget install 7zip.7zip"}
              </div>
            </div>
          </div>
          <Tag
            text={sevenZip?.available ? "Available" : "Optional"}
            color={sevenZip?.available ? "var(--safe)" : "var(--review)"}
          />
        </div>

        <SectionLabel title="Create Verified .7z Archive" />
        <div className="card" style={{ display: "flex", flexDirection: "column", gap: 14 }}>
          <div style={{ display: "flex", flexDirection: "column", gap: 5 }}>
            <label style={{ fontSize: 12, fontWeight: 600 }}>File or Folder to Compress</label>
            <input
              type="text"
              placeholder="C:\Users\you\Projects\old-project"
              value={sourcePath}
              onChange={(e) => setSourcePath(e.target.value)}
              style={{
                height: 34,
                padding: "0 10px",
                borderRadius: 8,
                border: "1px solid var(--line)",
                background: "var(--bg)",
                color: "var(--text-1)",
                fontFamily: "var(--font-mono)",
                fontSize: 12,
              }}
            />
          </div>

          <div style={{ display: "flex", flexDirection: "column", gap: 5 }}>
            <label style={{ fontSize: 12, fontWeight: 600 }}>
              Output Folder <span style={{ color: "var(--text-3)", fontWeight: 400 }}>(optional — defaults next to source)</span>
            </label>
            <input
              type="text"
              placeholder="Leave blank to place archive beside source"
              value={destinationDir}
              onChange={(e) => setDestinationDir(e.target.value)}
              style={{
                height: 34,
                padding: "0 10px",
                borderRadius: 8,
                border: "1px solid var(--line)",
                background: "var(--bg)",
                color: "var(--text-1)",
                fontFamily: "var(--font-mono)",
                fontSize: 12,
              }}
            />
          </div>

          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", flexWrap: "wrap", gap: 12 }}>
            <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
              <span style={{ fontSize: 12.5, fontWeight: 500 }}>Compression Level</span>
              <div className="segmented">
                {[
                  [1, "Fast"],
                  [5, "Normal"],
                  [9, "Ultra"],
                ].map(([val, label]) => (
                  <button
                    key={val}
                    type="button"
                    className={level === val ? "active" : ""}
                    onClick={() => setLevel(val as number)}
                  >
                    {label}
                  </button>
                ))}
              </div>
            </div>

            <label style={{ display: "inline-flex", alignItems: "center", gap: 7, fontSize: 12.5, cursor: "pointer" }}>
              <input
                type="checkbox"
                checked={verify}
                onChange={(e) => setVerify(e.target.checked)}
              />
              <span>Verify archive integrity (`7z t`) after creation</span>
            </label>
          </div>

          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", paddingTop: 4 }}>
            <span style={{ fontSize: 11.5, color: "var(--text-3)" }}>
              Originals are never modified or deleted by Compress.
            </span>
            <button
              className="btn btn-primary btn-lg"
              disabled={!sevenZip?.available || !sourcePath.trim() || working || busy}
              onClick={runCompress}
            >
              <Archive size={14} />
              {working ? "Compressing & Verifying…" : "Create .7z Archive"}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}

export function ArchivesScreen({
  homeDir,
  records,
  onVerify,
  onRemoveRecord,
  onGoCompress,
}: {
  homeDir: string;
  records: ArchiveRecord[];
  onVerify: (id: string) => Promise<void>;
  onRemoveRecord: (id: string) => Promise<void>;
  onGoCompress: () => void;
}) {
  const [verifyingId, setVerifyingId] = useState<string | null>(null);

  return (
    <div className="screen-scroll">
      <div className="screen-inner">
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
          <span style={{ fontSize: 12.5, color: "var(--text-2)" }}>
            {records.length} archive{records.length === 1 ? "" : "s"} in history
          </span>
          <button className="btn btn-primary" onClick={onGoCompress}>
            <Archive size={12.5} />
            New Archive
          </button>
        </div>

        {records.length === 0 ? (
          <EmptyCard
            icon={<FileArchive size={28} />}
            title="No archives yet"
            subtitle="Create an integrity-verified .7z archive in Compress and it will appear here."
            actionLabel="Open Compress"
            onAction={onGoCompress}
          />
        ) : (
          <div className="card" style={{ padding: 0, overflow: "hidden" }}>
            {records.map((r, idx) => {
              const saved =
                r.originalSize > 0
                  ? Math.max(0, Math.round((1 - r.archiveSize / r.originalSize) * 100))
                  : 0;
              return (
                <div
                  key={r.id}
                  style={{
                    display: "flex",
                    alignItems: "center",
                    gap: 12,
                    padding: "11px 16px",
                    borderTop: idx === 0 ? "none" : "1px solid var(--line)",
                  }}
                >
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                      <span style={{ fontSize: 13.5, fontWeight: 600 }}>{r.sourceName}.7z</span>
                      <Tag
                        text={r.verified ? "Verified" : "Unverified"}
                        color={r.verified ? "var(--safe)" : "var(--review)"}
                      />
                      <Tag text={`-${saved}%`} color="var(--accent)" />
                    </div>
                    <div
                      className="mono"
                      style={{
                        fontSize: 11,
                        color: "var(--text-3)",
                        overflow: "hidden",
                        textOverflow: "ellipsis",
                        whiteSpace: "nowrap",
                        marginTop: 2,
                      }}
                    >
                      {shortPath(r.archivePath, homeDir)} · {relativeTime(r.createdAt)}
                    </div>
                  </div>

                  <div style={{ textAlign: "right" }}>
                    <div className="mono" style={{ fontSize: 12.5, fontWeight: 600 }}>
                      {formatBytes(r.archiveSize)}
                    </div>
                    <div className="mono" style={{ fontSize: 10.5, color: "var(--text-3)" }}>
                      from {formatBytes(r.originalSize)}
                    </div>
                  </div>

                  <button
                    className="btn btn-sm"
                    disabled={verifyingId === r.id}
                    onClick={async () => {
                      setVerifyingId(r.id);
                      try {
                        await onVerify(r.id);
                      } finally {
                        setVerifyingId(null);
                      }
                    }}
                  >
                    <ShieldCheck size={11.5} />
                    {verifyingId === r.id ? "Checking…" : "Verify"}
                  </button>

                  <button
                    className="btn btn-sm btn-icon"
                    title="Show in Explorer"
                    onClick={() => api.revealPath(r.archivePath)}
                  >
                    <FolderOpen size={12} />
                  </button>

                  <button
                    className="btn btn-sm btn-icon"
                    title="Remove from list"
                    onClick={() => onRemoveRecord(r.id)}
                  >
                    <Trash2 size={12} />
                  </button>
                </div>
              );
            })}
          </div>
        )}
      </div>
    </div>
  );
}
