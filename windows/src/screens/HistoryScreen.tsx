import { Clock, RotateCcw } from "lucide-react";
import { EmptyCard, HoldButton, Tag } from "../components/Design";
import { formatBytes, relativeTime, shortPath } from "../lib/tauri";
import type { HistoryEntry } from "../types";

export function HistoryScreen({
  homeDir,
  entries,
  busy,
  onRestore,
  onPurge,
  onClearLog,
}: {
  homeDir: string;
  entries: HistoryEntry[];
  busy: boolean;
  onRestore: (ids: string[]) => Promise<void>;
  onPurge: (ids: string[]) => Promise<void>;
  onClearLog: () => Promise<void>;
}) {
  const trashed = entries.filter((e) => e.status === "trashed");

  return (
    <div className="screen-scroll">
      <div className="screen-inner">
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
          <span style={{ fontSize: 12.5, color: "var(--text-2)" }}>
            {trashed.length} active in Recycle Bin · {entries.length} total recorded
          </span>
          <div style={{ display: "flex", gap: 8 }}>
            {trashed.length > 0 && (
              <button
                className="btn"
                disabled={busy}
                onClick={() => onRestore(trashed.map((e) => e.id))}
              >
                <RotateCcw size={12.5} />
                Restore All
              </button>
            )}
            {entries.length > 0 && (
              <button className="btn" disabled={busy} onClick={onClearLog}>
                Clear Log
              </button>
            )}
          </div>
        </div>

        {entries.length === 0 ? (
          <EmptyCard
            icon={<Clock size={28} />}
            title="Nothing removed yet"
            subtitle="Items you move to the Recycle Bin from Reclaim will appear here so you can restore them in one click."
          />
        ) : (
          <div className="card" style={{ padding: 0, overflow: "hidden" }}>
            {entries.map((entry, idx) => {
              const statusColor =
                entry.status === "restored"
                  ? "var(--safe)"
                  : entry.status === "purged"
                    ? "var(--text-3)"
                    : "var(--review)";

              return (
                <div
                  key={entry.id}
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
                      <span
                        style={{
                          fontSize: 13,
                          fontWeight: 600,
                          overflow: "hidden",
                          textOverflow: "ellipsis",
                          whiteSpace: "nowrap",
                        }}
                      >
                        {entry.name}
                      </span>
                      <Tag text={entry.status} color={statusColor} />
                      <Tag text={entry.source} color="var(--accent)" />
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
                      {shortPath(entry.originalPath, homeDir)} · {relativeTime(entry.removedAt)}
                    </div>
                  </div>

                  <span className="mono" style={{ fontSize: 12.5, fontWeight: 600 }}>
                    {formatBytes(entry.size)}
                  </span>

                  {entry.status === "trashed" && (
                    <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
                      <button
                        className="btn btn-sm"
                        disabled={busy}
                        onClick={() => onRestore([entry.id])}
                      >
                        <RotateCcw size={11} />
                        Put Back
                      </button>
                      <HoldButton
                        title="Hold to purge"
                        permanent
                        width={142}
                        disabled={busy}
                        onConfirm={() => onPurge([entry.id])}
                      />
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        )}

        {trashed.length > 1 && (
          <div style={{ display: "flex", justifyContent: "flex-end" }}>
            <HoldButton
              title={`Hold to permanently delete all (${trashed.length})`}
              permanent
              width={290}
              disabled={busy}
              onConfirm={() => onPurge(trashed.map((e) => e.id))}
            />
          </div>
        )}
      </div>
    </div>
  );
}
