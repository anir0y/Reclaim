import { useEffect, useMemo, useState } from "react";
import { Eye, FolderOpen, RefreshCw, Sparkles, Terminal, Wand2 } from "lucide-react";
import { Check, EmptyCard, HoldButton, Tag, Working } from "../components/Design";
import { api, formatBytes, relativeTime } from "../lib/tauri";
import type { AiProviderInfo, AiRecommendation, AppSettings, SmartCandidate } from "../types";

export function SmartCleanupScreen({
  settings,
  providers,
  busy,
  onTrash,
}: {
  settings: AppSettings;
  providers: AiProviderInfo[];
  busy: boolean;
  onTrash: (items: [string, number][], source: string) => Promise<void>;
}) {
  const [items, setItems] = useState<SmartCandidate[]>([]);
  const [loading, setLoading] = useState(true);
  const [selected, setSelected] = useState<Set<string>>(new Set());
  const [aiResults, setAiResults] = useState<Record<string, AiRecommendation>>({});
  const [aiRunning, setAiRunning] = useState(false);
  const [aiError, setAiError] = useState<string | null>(null);
  const [previewPrompt, setPreviewPrompt] = useState<string | null>(null);

  const load = () => {
    setLoading(true);
    api
      .scanSmartCandidates()
      .then((res) => {
        setItems(res);
        setLoading(false);
      })
      .catch(() => setLoading(false));
  };

  useEffect(() => {
    load();
  }, []);

  const activeProvider = providers.find((p) => p.id === settings.aiProvider);

  const runAi = async () => {
    setAiRunning(true);
    setAiError(null);
    try {
      const recs = await api.runAiTriage(settings.aiProvider, items);
      const map: Record<string, AiRecommendation> = {};
      const autoSafe = new Set(selected);
      for (const r of recs) {
        map[r.path] = r;
        if (r.verdict === "safe") autoSafe.add(r.path);
      }
      setAiResults(map);
      setSelected(autoSafe);
    } catch (e) {
      setAiError(String(e));
    } finally {
      setAiRunning(false);
    }
  };

  const openPreview = async () => {
    const text = await api.previewAiPrompt(items);
    setPreviewPrompt(text);
  };

  const selectedEntries = useMemo(() => {
    return items
      .filter((i) => selected.has(i.path))
      .map((i) => [i.path, i.size] as [string, number]);
  }, [items, selected]);

  const selectedBytes = selectedEntries.reduce((a, [, b]) => a + b, 0);

  return (
    <div style={{ display: "flex", flexDirection: "column", height: "100%", minHeight: 0 }}>
      <div className="screen-scroll">
        <div className="screen-inner">
          {/* Local AI Bar */}
          <div
            className="card"
            style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12, flexWrap: "wrap" }}
          >
            <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
              <div
                style={{
                  width: 34,
                  height: 34,
                  borderRadius: 9,
                  background: "rgba(var(--accent-rgb), 0.14)",
                  color: "var(--accent)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                }}
              >
                <Terminal size={16} />
              </div>
              <div>
                <div style={{ fontSize: 13.5, fontWeight: 600 }}>
                  Local AI Triage · {activeProvider?.name ?? settings.aiProvider}
                </div>
                <div style={{ fontSize: 11.5, color: "var(--text-2)" }}>
                  {activeProvider?.available
                    ? "Runs locally on demand — nothing is sent until you click Ask."
                    : `Install ${settings.aiProvider} CLI or switch provider in Settings.`}
                </div>
              </div>
            </div>

            <div style={{ display: "flex", gap: 8 }}>
              <button className="btn" onClick={openPreview} disabled={items.length === 0}>
                <Eye size={13} />
                Preview Payload
              </button>
              <button
                className="btn btn-primary"
                onClick={runAi}
                disabled={aiRunning || items.length === 0 || !activeProvider?.available}
              >
                <Sparkles size={13} />
                {aiRunning ? "Asking…" : `Ask ${activeProvider?.name ?? "AI"}`}
              </button>
              <button className="btn btn-icon" onClick={load} disabled={loading}>
                <RefreshCw size={13} />
              </button>
            </div>
          </div>

          {aiError && (
            <div className="card" style={{ borderColor: "var(--review)", fontSize: 12.5, color: "var(--review)" }}>
              {aiError}
            </div>
          )}

          {previewPrompt && (
            <div className="card" style={{ display: "flex", flexDirection: "column", gap: 10 }}>
              <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
                <strong style={{ fontSize: 13 }}>Exact Metadata Payload</strong>
                <button className="btn btn-sm" onClick={() => setPreviewPrompt(null)}>
                  Close
                </button>
              </div>
              <pre
                className="mono"
                style={{
                  fontSize: 11,
                  color: "var(--text-2)",
                  background: "var(--bg)",
                  padding: 12,
                  borderRadius: 8,
                  maxHeight: 220,
                  overflow: "auto",
                  whiteSpace: "pre-wrap",
                }}
              >
                {previewPrompt}
              </pre>
            </div>
          )}

          {loading ? (
            <Working status="Inspecting Downloads and Desktop…" />
          ) : items.length === 0 ? (
            <EmptyCard
              icon={<Wand2 size={28} />}
              title="Downloads & Desktop look clean"
              subtitle="No triage candidates were found."
            />
          ) : (
            <div className="card" style={{ padding: 0, overflow: "hidden" }}>
              {items.map((item, idx) => {
                const rec = aiResults[item.path];
                const verdict = rec?.verdict ?? item.ruleHint;
                const reason = rec?.reason ?? item.ruleReason;
                const color =
                  verdict === "safe"
                    ? "var(--safe)"
                    : verdict === "review"
                      ? "var(--review)"
                      : "var(--text-2)";
                const checked = selected.has(item.path);

                return (
                  <div
                    key={item.path}
                    style={{
                      display: "flex",
                      alignItems: "center",
                      gap: 11,
                      padding: "10px 16px",
                      borderTop: idx === 0 ? "none" : "1px solid var(--line)",
                    }}
                  >
                    <Check
                      on={checked}
                      onChange={() => {
                        const next = new Set(selected);
                        if (next.has(item.path)) next.delete(item.path);
                        else next.add(item.path);
                        setSelected(next);
                      }}
                    />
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
                          {item.name}
                        </span>
                        <Tag text={rec ? `AI · ${verdict}` : verdict} color={color} />
                        <Tag text={item.location} color="var(--text-2)" />
                      </div>
                      <div style={{ fontSize: 11.5, color: "var(--text-2)", marginTop: 2 }}>
                        {reason} · Modified {relativeTime(item.modifiedAt)}
                      </div>
                    </div>
                    <span className="mono" style={{ fontSize: 12.5, fontWeight: 600 }}>
                      {formatBytes(item.size)}
                    </span>
                    <button
                      className="btn btn-sm btn-icon"
                      title="Show in Explorer"
                      onClick={() => api.revealPath(item.path)}
                    >
                      <FolderOpen size={12} />
                    </button>
                  </div>
                );
              })}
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
                await onTrash(selectedEntries, "Smart Cleanup");
                setSelected(new Set());
                load();
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}
