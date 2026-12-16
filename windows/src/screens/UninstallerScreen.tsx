import { useEffect, useMemo, useState } from "react";
import {
  ChevronDown,
  ChevronRight,
  ExternalLink,
  FolderOpen,
  Gamepad2,
  PackageMinus,
  RefreshCw,
  Search,
} from "lucide-react";
import { Check, EmptyCard, HoldButton, Tag, Working } from "../components/Design";
import { api, formatBytes, shortPath } from "../lib/tauri";
import type { InstalledApp } from "../types";

export function UninstallerScreen({
  homeDir,
  busy,
  onTrash,
  onNotify,
}: {
  homeDir: string;
  busy: boolean;
  onTrash: (items: [string, number][], source: string) => Promise<void>;
  onNotify: (msg: string, isError?: boolean) => void;
}) {
  const [apps, setApps] = useState<InstalledApp[]>([]);
  const [loading, setLoading] = useState(true);
  const [query, setQuery] = useState("");
  const [expanded, setExpanded] = useState<Record<string, boolean>>({});
  const [selectedLeftovers, setSelectedLeftovers] = useState<Set<string>>(new Set());

  const load = () => {
    setLoading(true);
    api
      .listInstalledApps()
      .then((res) => {
        setApps(res);
        setLoading(false);
      })
      .catch((e) => {
        onNotify(String(e), true);
        setLoading(false);
      });
  };

  useEffect(() => {
    load();
  }, []);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return apps;
    return apps.filter(
      (a) =>
        a.name.toLowerCase().includes(q) ||
        a.publisher.toLowerCase().includes(q) ||
        (a.launcher ?? "").toLowerCase().includes(q),
    );
  }, [apps, query]);

  const leftoverSizeMap = useMemo(() => {
    const m = new Map<string, number>();
    for (const a of apps) {
      for (const l of a.leftovers) m.set(l.path, l.size);
    }
    return m;
  }, [apps]);

  const selectedEntries = useMemo(() => {
    const out: [string, number][] = [];
    for (const p of selectedLeftovers) {
      const sz = leftoverSizeMap.get(p);
      if (sz !== undefined) out.push([p, sz]);
    }
    return out;
  }, [selectedLeftovers, leftoverSizeMap]);

  const selectedBytes = selectedEntries.reduce((a, [, b]) => a + b, 0);

  const toggleLeftover = (path: string) => {
    const next = new Set(selectedLeftovers);
    if (next.has(path)) next.delete(path);
    else next.add(path);
    setSelectedLeftovers(next);
  };

  const runUninstall = async (app: InstalledApp) => {
    if (!app.uninstallString) return;
    try {
      await api.launchUninstaller(app.uninstallString);
      onNotify(`Launched official uninstaller for ${app.name}`);
    } catch (e) {
      onNotify(String(e), true);
    }
  };

  return (
    <div style={{ display: "flex", flexDirection: "column", height: "100%", minHeight: 0 }}>
      <div className="screen-scroll">
        <div className="screen-inner">
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <div style={{ position: "relative", flex: 1, maxWidth: 360 }}>
              <Search
                size={13}
                style={{
                  position: "absolute",
                  left: 10,
                  top: "50%",
                  transform: "translateY(-50%)",
                  color: "var(--text-3)",
                }}
              />
              <input
                type="text"
                placeholder="Search apps, publishers, or launchers…"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                style={{
                  width: "100%",
                  height: 30,
                  padding: "0 10px 0 30px",
                  borderRadius: 8,
                  border: "1px solid var(--line)",
                  background: "var(--card)",
                  color: "var(--text-1)",
                  fontSize: 12.5,
                }}
              />
            </div>

            <span style={{ fontSize: 12, color: "var(--text-2)" }}>
              {filtered.length} applications
            </span>

            <button
              className="btn"
              style={{ marginLeft: "auto" }}
              onClick={load}
              disabled={loading || busy}
            >
              <RefreshCw size={12.5} />
              {loading ? "Scanning…" : "Rescan"}
            </button>
          </div>

          {loading ? (
            <Working status="Reading installed apps, game launchers, and AppData leftovers…" />
          ) : filtered.length === 0 ? (
            <EmptyCard
              icon={<PackageMinus size={28} />}
              title="No matching applications"
              subtitle="Try clearing your search filter or rescanning."
            />
          ) : (
            <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
              {filtered.map((app) => {
                const isOpen = !!expanded[app.id];
                const leftoverTotal = app.leftovers.reduce((a, b) => a + b.size, 0);

                return (
                  <div key={app.id} className="card" style={{ padding: 0, overflow: "hidden" }}>
                    <div
                      onClick={() => setExpanded((p) => ({ ...p, [app.id]: !p[app.id] }))}
                      style={{
                        display: "flex",
                        alignItems: "center",
                        gap: 12,
                        padding: "12px 16px",
                        cursor: "pointer",
                      }}
                    >
                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap" }}>
                          <span style={{ fontSize: 13.5, fontWeight: 600 }}>{app.name}</span>
                          {app.version && (
                            <span className="mono" style={{ fontSize: 11, color: "var(--text-3)" }}>
                              v{app.version}
                            </span>
                          )}
                          {app.launcher && (
                            <Tag text={app.launcher} color="var(--group-movies)" />
                          )}
                          {app.leftovers.length > 0 && (
                            <Tag
                              text={`${app.leftovers.length} leftovers · ${formatBytes(leftoverTotal)}`}
                              color="var(--review)"
                            />
                          )}
                        </div>
                        <div style={{ fontSize: 11.5, color: "var(--text-2)", marginTop: 2 }}>
                          {app.publisher || "Unknown publisher"}
                          {app.installLocation ? ` · ${shortPath(app.installLocation, homeDir)}` : ""}
                        </div>
                      </div>

                      <span className="mono" style={{ fontSize: 13, fontWeight: 600 }}>
                        {formatBytes(app.estimatedSize)}
                      </span>

                      {app.uninstallString && (
                        <button
                          className="btn btn-sm"
                          onClick={(e) => {
                            e.stopPropagation();
                            runUninstall(app);
                          }}
                          title={
                            app.launcher
                              ? `Uninstall via ${app.launcher}`
                              : "Launch official Windows uninstaller"
                          }
                        >
                          {app.launcher ? <Gamepad2 size={11.5} /> : <ExternalLink size={11.5} />}
                          Uninstall
                        </button>
                      )}

                      {app.installLocation && (
                        <button
                          className="btn btn-sm btn-icon"
                          title="Show install folder"
                          onClick={(e) => {
                            e.stopPropagation();
                            api.revealPath(app.installLocation!);
                          }}
                        >
                          <FolderOpen size={12} />
                        </button>
                      )}

                      <span style={{ color: "var(--text-3)", display: "flex" }}>
                        {isOpen ? <ChevronDown size={14} /> : <ChevronRight size={14} />}
                      </span>
                    </div>

                    {isOpen && (
                      <div style={{ borderTop: "1px solid var(--line)", padding: "8px 0" }}>
                        {app.leftovers.length === 0 ? (
                          <div style={{ padding: "8px 16px", fontSize: 12, color: "var(--text-3)" }}>
                            No matching AppData or cache leftovers detected.
                          </div>
                        ) : (
                          app.leftovers.map((l) => (
                            <div
                              key={l.path}
                              style={{
                                display: "flex",
                                alignItems: "center",
                                gap: 10,
                                padding: "7px 16px 7px 26px",
                              }}
                            >
                              <Check
                                on={selectedLeftovers.has(l.path)}
                                color="var(--review)"
                                onChange={() => toggleLeftover(l.path)}
                              />
                              <div style={{ flex: 1, minWidth: 0 }}>
                                <div style={{ display: "flex", alignItems: "center", gap: 7 }}>
                                  <span style={{ fontSize: 12.5, fontWeight: 500 }}>{l.name}</span>
                                  <Tag text={l.kind} color="var(--group-appData)" />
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
                                  {shortPath(l.path, homeDir)}
                                </div>
                              </div>
                              <span className="mono" style={{ fontSize: 12, color: "var(--text-2)" }}>
                                {formatBytes(l.size)}
                              </span>
                              <button
                                className="btn btn-sm btn-icon"
                                title="Show in Explorer"
                                onClick={() => api.revealPath(l.path)}
                              >
                                <FolderOpen size={12} />
                              </button>
                            </div>
                          ))
                        )}
                      </div>
                    )}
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
                {selectedEntries.length} app leftover{selectedEntries.length === 1 ? "" : "s"} selected
              </span>
              <button className="btn btn-sm" onClick={() => setSelectedLeftovers(new Set())}>
                Clear
              </button>
            </div>
            <HoldButton
              title={`Hold to move ${formatBytes(selectedBytes)}`}
              disabled={busy}
              onConfirm={async () => {
                await onTrash(selectedEntries, "Uninstall Apps");
                setSelectedLeftovers(new Set());
                load();
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}
