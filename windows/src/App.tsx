import { useCallback, useEffect, useMemo, useState } from "react";
import { Toast } from "./components/Design";
import { Sidebar } from "./components/Sidebar";
import { api, formatBytes } from "./lib/tauri";
import { AuthorScreen } from "./screens/AuthorScreen";
import { CleanUpScreen } from "./screens/CleanUpScreen";
import { ArchivesScreen, CompressScreen } from "./screens/CompressArchivesScreens";
import { HistoryScreen } from "./screens/HistoryScreen";
import { DuplicatesScreen, LargeFilesScreen } from "./screens/InspectScreens";
import { SettingsScreen } from "./screens/SettingsScreen";
import { SmartCleanupScreen } from "./screens/SmartCleanupScreen";
import { StorageMapScreen } from "./screens/StorageMapScreen";
import { UninstallerScreen } from "./screens/UninstallerScreen";
import {
  TOOLS,
  type AiProviderInfo,
  type AppSettings,
  type ArchiveRecord,
  type CleanupCategory,
  type DiskInfo,
  type DuplicateGroup,
  type HistoryEntry,
  type LargeFile,
  type SevenZipStatus,
  type ToastBanner,
  type ToolId,
  type UsageSlice,
} from "./types";

const DEFAULT_SETTINGS: AppSettings = {
  appearance: "system",
  aiProvider: "claude",
  openrouterModel: "anthropic/claude-sonnet-4",
  neverTouch: [],
  largeFileThresholdMb: 100,
};

export function App() {
  const [tool, setTool] = useState<ToolId>("cleanUp");
  const [homeDir, setHomeDir] = useState("");
  const [disk, setDisk] = useState<DiskInfo | null>(null);
  const [slices, setSlices] = useState<UsageSlice[]>([]);
  const [measuring, setMeasuring] = useState(true);
  const [categories, setCategories] = useState<CleanupCategory[]>([]);
  const [scanning, setScanning] = useState(true);
  const [lastScan, setLastScan] = useState<Date | null>(null);

  const [largeFiles, setLargeFiles] = useState<LargeFile[]>([]);
  const [largeScanned, setLargeScanned] = useState(false);
  const [largeScanning, setLargeScanning] = useState(false);

  const [dupGroups, setDupGroups] = useState<DuplicateGroup[]>([]);
  const [dupScanned, setDupScanned] = useState(false);
  const [dupScanning, setDupScanning] = useState(false);

  const [history, setHistory] = useState<HistoryEntry[]>([]);
  const [archives, setArchives] = useState<ArchiveRecord[]>([]);
  const [sevenZip, setSevenZip] = useState<SevenZipStatus | null>(null);
  const [settings, setSettings] = useState<AppSettings>(DEFAULT_SETTINGS);
  const [providers, setProviders] = useState<AiProviderInfo[]>([]);

  const [mapInitialPath, setMapInitialPath] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [banner, setBanner] = useState<ToastBanner | null>(null);

  // Sync light/dark theme attribute on <html>
  useEffect(() => {
    const apply = () => {
      const dark =
        settings.appearance === "dark" ||
        (settings.appearance === "system" &&
          window.matchMedia("(prefers-color-scheme: dark)").matches);
      document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
    };
    apply();
    const mq = window.matchMedia("(prefers-color-scheme: dark)");
    mq.addEventListener("change", apply);
    return () => mq.removeEventListener("change", apply);
  }, [settings.appearance]);

  const refreshPrimary = useCallback(async () => {
    setMeasuring(true);
    setScanning(true);
    try {
      const d = await api.getDiskInfo();
      setDisk(d);
    } catch {
      // ignore
    }
    api
      .scanBreakdown()
      .then((res) => setSlices(res))
      .finally(() => setMeasuring(false));
    api
      .scanCleanup()
      .then((res) => {
        setCategories(res);
        setLastScan(new Date());
      })
      .finally(() => setScanning(false));
  }, []);

  useEffect(() => {
    api.getHomeDir().then(setHomeDir).catch(() => {});
    api.getHistory().then(setHistory).catch(() => {});
    api.listArchives().then(setArchives).catch(() => {});
    api.sevenZipStatus().then(setSevenZip).catch(() => {});
    api.getSettings().then(setSettings).catch(() => {});
    api.detectAiProviders().then(setProviders).catch(() => {});
    refreshPrimary();
  }, [refreshPrimary]);

  const showToast = (message: string, opts?: { isError?: boolean; entries?: HistoryEntry[] }) => {
    setBanner({
      id: `${Date.now()}`,
      message,
      isError: opts?.isError,
      entries: opts?.entries,
    });
  };

  const handleTrash = async (items: [string, number][], source: string) => {
    setBusy(true);
    try {
      const res = await api.moveToTrash(items, source);
      const updatedHistory = await api.getHistory();
      setHistory(updatedHistory);
      if (res.entries.length > 0) {
        showToast(
          `Moved ${res.entries.length} item${res.entries.length === 1 ? "" : "s"} (${formatBytes(res.freedBytes)}) to Recycle Bin`,
          { entries: res.entries },
        );
      } else if (res.errors.length > 0) {
        showToast(res.errors[0], { isError: true });
      }
      refreshPrimary();
    } catch (e) {
      showToast(String(e), { isError: true });
    } finally {
      setBusy(false);
    }
  };

  const handleRestore = async (ids: string[]) => {
    setBusy(true);
    try {
      const next = await api.restoreHistory(ids);
      setHistory(next);
      showToast(`Restored ${ids.length} item${ids.length === 1 ? "" : "s"} from Recycle Bin`);
      refreshPrimary();
    } catch (e) {
      showToast(String(e), { isError: true });
    } finally {
      setBusy(false);
    }
  };

  const handlePurge = async (ids: string[]) => {
    setBusy(true);
    try {
      const next = await api.purgeHistory(ids);
      setHistory(next);
      showToast(`Permanently deleted ${ids.length} item${ids.length === 1 ? "" : "s"}`);
    } catch (e) {
      showToast(String(e), { isError: true });
    } finally {
      setBusy(false);
    }
  };

  const handleClearHistory = async () => {
    setBusy(true);
    try {
      const next = await api.clearHistory();
      setHistory(next);
    } finally {
      setBusy(false);
    }
  };

  const handleNeverTouch = async (path: string) => {
    try {
      const next = await api.addNeverTouch(path);
      setSettings(next);
      showToast("Added to Never Touch exclusions");
      refreshPrimary();
    } catch (e) {
      showToast(String(e), { isError: true });
    }
  };

  const handleSaveSettings = async (next: AppSettings) => {
    const saved = await api.saveSettings(next);
    setSettings(saved);
  };

  const scanLarge = async () => {
    setLargeScanning(true);
    try {
      const res = await api.scanLargeFiles(settings.largeFileThresholdMb);
      setLargeFiles(res);
      setLargeScanned(true);
    } finally {
      setLargeScanning(false);
    }
  };

  const scanDups = async () => {
    setDupScanning(true);
    try {
      const res = await api.scanDuplicates();
      setDupGroups(res);
      setDupScanned(true);
    } finally {
      setDupScanning(false);
    }
  };

  const safeTotal = useMemo(
    () => categories.filter((c) => c.safety === "safe").reduce((s, c) => s + c.totalSize, 0),
    [categories],
  );

  const badges: Partial<Record<ToolId, string>> = {
    cleanUp: lastScan && safeTotal > 0 ? formatBytes(safeTotal) : undefined,
    large: largeScanned ? String(largeFiles.length) : undefined,
    duplicates: dupScanned ? String(dupGroups.length) : undefined,
    archives: archives.length > 0 ? String(archives.length) : undefined,
    history: history.length > 0 ? String(history.length) : undefined,
    author: "@anir0y",
  };

  const activeMeta = TOOLS[tool];

  return (
    <div className="app-shell">
      <Sidebar active={tool} onSelect={setTool} disk={disk} badges={badges} />

      <main className="main-area">
        <Toast
          banner={banner}
          onDismiss={() => setBanner(null)}
          onPutBack={(ids) => {
            setBanner(null);
            handleRestore(ids);
          }}
        />

        <header className="header-bar">
          <div>
            <div className="header-title">{activeMeta.label}</div>
            <div className="header-subtitle">{activeMeta.subtitle}</div>
          </div>

          {tool === "cleanUp" && lastScan && !scanning && (
            <div
              style={{
                display: "inline-flex",
                alignItems: "center",
                gap: 6,
                padding: "5px 10px",
                borderRadius: 999,
                background: "var(--card)",
                border: "1px solid var(--line)",
                fontSize: 11.5,
                color: "var(--text-2)",
              }}
            >
              <span
                style={{
                  width: 6,
                  height: 6,
                  borderRadius: 999,
                  background: "var(--safe)",
                }}
              />
              <span>
                Scanned {lastScan.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}
              </span>
            </div>
          )}
        </header>

        <div style={{ flex: 1, minHeight: 0, display: "flex", flexDirection: "column" }}>
          {tool === "cleanUp" && (
            <CleanUpScreen
              disk={disk}
              homeDir={homeDir}
              slices={slices}
              measuring={measuring}
              categories={categories}
              scanning={scanning}
              busy={busy}
              onRescan={refreshPrimary}
              onTrash={handleTrash}
              onNeverTouch={handleNeverTouch}
              onOpenFolderInMap={(p) => {
                setMapInitialPath(p);
                setTool("storage");
              }}
            />
          )}

          {tool === "smart" && (
            <SmartCleanupScreen
              settings={settings}
              providers={providers}
              busy={busy}
              onTrash={handleTrash}
            />
          )}

          {tool === "storage" && (
            <StorageMapScreen
              homeDir={homeDir}
              initialPath={mapInitialPath}
              busy={busy}
              onTrash={handleTrash}
              onNeverTouch={handleNeverTouch}
            />
          )}

          {tool === "large" && (
            <LargeFilesScreen
              homeDir={homeDir}
              files={largeFiles}
              scanned={largeScanned}
              scanning={largeScanning}
              thresholdMb={settings.largeFileThresholdMb}
              busy={busy}
              onScan={scanLarge}
              onTrash={handleTrash}
              onNeverTouch={handleNeverTouch}
            />
          )}

          {tool === "duplicates" && (
            <DuplicatesScreen
              homeDir={homeDir}
              groups={dupGroups}
              scanned={dupScanned}
              scanning={dupScanning}
              busy={busy}
              onScan={scanDups}
              onTrash={handleTrash}
            />
          )}

          {tool === "history" && (
            <HistoryScreen
              homeDir={homeDir}
              entries={history}
              busy={busy}
              onRestore={handleRestore}
              onPurge={handlePurge}
              onClearLog={handleClearHistory}
            />
          )}

          {tool === "settings" && (
            <SettingsScreen
              settings={settings}
              providers={providers}
              onSave={handleSaveSettings}
            />
          )}

          {tool === "author" && <AuthorScreen />}

          {tool === "apps" && (
            <UninstallerScreen
              homeDir={homeDir}
              busy={busy}
              onTrash={handleTrash}
              onNotify={(msg, isError) => showToast(msg, { isError })}
            />
          )}

          {tool === "compress" && (
            <CompressScreen
              sevenZip={sevenZip}
              busy={busy}
              onCreated={(rec) => setArchives((prev) => [rec, ...prev])}
              onNotify={(msg, isError) => showToast(msg, { isError })}
            />
          )}

          {tool === "archives" && (
            <ArchivesScreen
              homeDir={homeDir}
              records={archives}
              onVerify={async (id) => {
                try {
                  const next = await api.verifyArchive(id);
                  setArchives(next);
                  showToast("Archive integrity verified");
                } catch (e) {
                  showToast(String(e), { isError: true });
                }
              }}
              onRemoveRecord={async (id) => {
                const next = await api.removeArchiveRecord(id);
                setArchives(next);
              }}
              onGoCompress={() => setTool("compress")}
            />
          )}
        </div>
      </main>
    </div>
  );
}
export default App;
