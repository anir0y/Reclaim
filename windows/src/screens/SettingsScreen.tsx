import { useState } from "react";
import { CheckCircle2, Monitor, Moon, Plus, ShieldBan, Sun, Trash2, XCircle } from "lucide-react";
import { SectionLabel, Tag } from "../components/Design";
import type { AiProviderInfo, AppSettings } from "../types";

export function SettingsScreen({
  settings,
  providers,
  onSave,
}: {
  settings: AppSettings;
  providers: AiProviderInfo[];
  onSave: (next: AppSettings) => Promise<void>;
}) {
  const [newPath, setNewPath] = useState("");

  const addExclusion = async () => {
    const trimmed = newPath.trim();
    if (!trimmed || settings.neverTouch.includes(trimmed)) return;
    await onSave({ ...settings, neverTouch: [...settings.neverTouch, trimmed] });
    setNewPath("");
  };

  const removeExclusion = async (p: string) => {
    await onSave({
      ...settings,
      neverTouch: settings.neverTouch.filter((x) => x !== p),
    });
  };

  return (
    <div className="screen-scroll">
      <div className="screen-inner" style={{ maxWidth: 820 }}>
        <SectionLabel title="Appearance" />
        <div
          className="card"
          style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 16 }}
        >
          <div>
            <div style={{ fontSize: 13.5, fontWeight: 600 }}>Theme</div>
            <div style={{ fontSize: 12, color: "var(--text-2)" }}>
              Follow Windows appearance or lock Light / Dark mode
            </div>
          </div>
          <div className="segmented">
            {(
              [
                ["system", "System", <Monitor key="s" size={12} />],
                ["light", "Light", <Sun key="l" size={12} />],
                ["dark", "Dark", <Moon key="d" size={12} />],
              ] as const
            ).map(([val, label, icon]) => (
              <button
                key={val}
                className={settings.appearance === val ? "active" : ""}
                onClick={() => onSave({ ...settings, appearance: val })}
              >
                {icon}
                {label}
              </button>
            ))}
          </div>
        </div>

        <SectionLabel title="Smart Removals · Local AI CLIs" />
        <div className="card" style={{ display: "flex", flexDirection: "column", gap: 12 }}>
          <div style={{ fontSize: 12, color: "var(--text-2)" }}>
            Reclaim invokes local AI CLIs directly on your machine only when you click Ask. No API key required.
          </div>
          {providers.map((p) => {
            const active = settings.aiProvider === p.id;
            return (
              <div
                key={p.id}
                onClick={() => onSave({ ...settings, aiProvider: p.id as AppSettings["aiProvider"] })}
                style={{
                  display: "flex",
                  alignItems: "center",
                  gap: 12,
                  padding: "10px 12px",
                  borderRadius: 10,
                  border: `1px solid ${active ? "var(--accent)" : "var(--line)"}`,
                  background: active ? "rgba(var(--accent-rgb), 0.08)" : "transparent",
                  cursor: "pointer",
                }}
              >
                {p.available ? (
                  <CheckCircle2 size={16} style={{ color: "var(--safe)" }} />
                ) : (
                  <XCircle size={16} style={{ color: "var(--text-3)" }} />
                )}
                <div style={{ flex: 1 }}>
                  <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                    <span style={{ fontSize: 13, fontWeight: 600 }}>{p.name}</span>
                    <Tag text={p.available ? "Detected" : "Not Found"} color={p.available ? "var(--safe)" : "var(--text-3)"} />
                  </div>
                  <div className="mono" style={{ fontSize: 11, color: "var(--text-3)", marginTop: 2 }}>
                    {p.resolvedPath ?? `Command '${p.command}' not in PATH`}
                  </div>
                </div>
                {active && <Tag text="Active" color="var(--accent)" />}
              </div>
            );
          })}
        </div>

        <SectionLabel title="Scanner Preferences" />
        <div
          className="card"
          style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 16 }}
        >
          <div>
            <div style={{ fontSize: 13.5, fontWeight: 600 }}>Large Files Threshold</div>
            <div style={{ fontSize: 12, color: "var(--text-2)" }}>
              Minimum size for files listed in Large Files
            </div>
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <input
              type="range"
              min={50}
              max={1000}
              step={50}
              value={settings.largeFileThresholdMb}
              onChange={(e) =>
                onSave({ ...settings, largeFileThresholdMb: Number(e.target.value) })
              }
            />
            <span className="mono" style={{ fontSize: 12.5, fontWeight: 600, minWidth: 64 }}>
              {settings.largeFileThresholdMb} MB
            </span>
          </div>
        </div>

        <SectionLabel title="Never Touch Exclusions" />
        <div className="card" style={{ display: "flex", flexDirection: "column", gap: 12 }}>
          <div style={{ display: "flex", gap: 8 }}>
            <input
              type="text"
              placeholder="C:\Users\you\ImportantFolder"
              value={newPath}
              onChange={(e) => setNewPath(e.target.value)}
              onKeyDown={(e) => e.key === "Enter" && addExclusion()}
              style={{
                flex: 1,
                height: 32,
                padding: "0 10px",
                borderRadius: 8,
                border: "1px solid var(--line)",
                background: "var(--bg)",
                color: "var(--text-1)",
                fontFamily: "var(--font-mono)",
                fontSize: 12,
              }}
            />
            <button className="btn btn-primary" onClick={addExclusion}>
              <Plus size={13} />
              Add Path
            </button>
          </div>

          {settings.neverTouch.length === 0 ? (
            <div style={{ fontSize: 12, color: "var(--text-3)", display: "flex", alignItems: "center", gap: 7 }}>
              <ShieldBan size={13} />
              No custom exclusions yet. System folders, Documents, and Desktop are always protected.
            </div>
          ) : (
            <div style={{ display: "flex", flexDirection: "column", gap: 6 }}>
              {settings.neverTouch.map((p) => (
                <div
                  key={p}
                  style={{
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "space-between",
                    padding: "7px 10px",
                    borderRadius: 8,
                    background: "var(--card-hi)",
                  }}
                >
                  <span className="mono" style={{ fontSize: 12 }}>
                    {p}
                  </span>
                  <button
                    className="btn btn-sm btn-icon btn-destructive"
                    onClick={() => removeExclusion(p)}
                  >
                    <Trash2 size={12} />
                  </button>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
