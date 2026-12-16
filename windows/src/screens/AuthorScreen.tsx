import { useState } from "react";
import { ArrowUpRight, Check, Copy, ShieldCheck, Terminal, Trash2 } from "lucide-react";
import { openUrl } from "@tauri-apps/plugin-opener";
import { Tag } from "../components/Design";
import { GitHubIcon, XBrandIcon } from "../components/Mark";

export function AuthorScreen() {
  const [copied, setCopied] = useState(false);

  const copyHandle = async () => {
    await navigator.clipboard.writeText("@anir0y");
    setCopied(true);
    setTimeout(() => setCopied(false), 1800);
  };

  return (
    <div className="screen-scroll">
      <div className="screen-inner" style={{ maxWidth: 880 }}>
        {/* Hero Profile Card */}
        <div className="card" style={{ padding: 22, display: "flex", flexDirection: "column", gap: 18 }}>
          <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
            <div
              style={{
                width: 64,
                height: 64,
                borderRadius: 16,
                background: "linear-gradient(135deg, var(--accent), var(--accent-secondary))",
                color: "#ffffff",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                fontSize: 24,
                fontWeight: 700,
                boxShadow: "0 4px 14px rgba(var(--accent-rgb), 0.3)",
              }}
            >
              AR
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
                <span style={{ fontSize: 20, fontWeight: 700, letterSpacing: -0.3 }}>Animesh Roy</span>
                <Tag text="@anir0y" color="var(--accent)" />
              </div>
              <div style={{ fontSize: 13, fontWeight: 500, color: "var(--text-2)", marginTop: 3 }}>
                Creator of Reclaim
              </div>
            </div>
            <button className="btn" onClick={copyHandle}>
              {copied ? <Check size={13} /> : <Copy size={13} />}
              {copied ? "Copied" : "Copy handle"}
            </button>
          </div>

          <p style={{ fontSize: 13, color: "var(--text-2)", lineHeight: 1.55 }}>
            Built for a calmer, faster PC — clear caches, inspect disk usage, and review files with
            local AI CLIs without risking what matters.
          </p>

          <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 12 }}>
            <button
              className="card"
              onClick={() => openUrl("https://github.com/anir0y")}
              style={{
                display: "flex",
                alignItems: "center",
                gap: 12,
                padding: "12px 14px",
                cursor: "pointer",
                textAlign: "left",
                color: "var(--text-1)",
                fontFamily: "var(--font-ui)",
              }}
            >
              <div
                style={{
                  width: 38,
                  height: 38,
                  borderRadius: 10,
                  background: "var(--card-hi)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                }}
              >
                <GitHubIcon size={18} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 13.5, fontWeight: 600 }}>GitHub</div>
                <div className="mono" style={{ fontSize: 11.5, color: "var(--text-2)" }}>
                  github.com/anir0y
                </div>
              </div>
              <ArrowUpRight size={14} style={{ color: "var(--text-3)" }} />
            </button>

            <button
              className="card"
              onClick={() => openUrl("https://x.com/anir0y")}
              style={{
                display: "flex",
                alignItems: "center",
                gap: 12,
                padding: "12px 14px",
                cursor: "pointer",
                textAlign: "left",
                color: "var(--text-1)",
                fontFamily: "var(--font-ui)",
              }}
            >
              <div
                style={{
                  width: 38,
                  height: 38,
                  borderRadius: 10,
                  background: "var(--card-hi)",
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                }}
              >
                <XBrandIcon size={16} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 13.5, fontWeight: 600 }}>X (Twitter)</div>
                <div className="mono" style={{ fontSize: 11.5, color: "var(--text-2)" }}>
                  x.com/anir0y
                </div>
              </div>
              <ArrowUpRight size={14} style={{ color: "var(--text-3)" }} />
            </button>
          </div>
        </div>

        {/* Core Principles */}
        <div style={{ display: "grid", gridTemplateColumns: "repeat(3, 1fr)", gap: 12 }}>
          {[
            {
              icon: <Trash2 size={16} />,
              color: "var(--safe)",
              title: "Recycle-Bin-First Safety",
              detail: "Every removal moves to Recycle Bin and can be restored in one click.",
            },
            {
              icon: <Terminal size={16} />,
              color: "var(--accent)",
              title: "Local-First AI",
              detail: "Works directly with Claude, Agy, and Codex CLIs on your Windows PC.",
            },
            {
              icon: <ShieldCheck size={16} />,
              color: "var(--group-apps)",
              title: "Fast & Lightweight",
              detail: "Rust parallel scanner with a native WebView2 UI built with Tauri v2.",
            },
          ].map((tile) => (
            <div key={tile.title} className="card" style={{ padding: 16, display: "flex", flexDirection: "column", gap: 8 }}>
              <div
                style={{
                  width: 34,
                  height: 34,
                  borderRadius: 9,
                  background: `color-mix(in srgb, ${tile.color} 14%, transparent)`,
                  color: tile.color,
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                }}
              >
                {tile.icon}
              </div>
              <div style={{ fontSize: 13, fontWeight: 600 }}>{tile.title}</div>
              <div style={{ fontSize: 11.5, color: "var(--text-2)", lineHeight: 1.45 }}>
                {tile.detail}
              </div>
            </div>
          ))}
        </div>

        {/* About Card */}
        <div className="card" style={{ display: "flex", flexDirection: "column", gap: 11 }}>
          <div style={{ fontSize: 14, fontWeight: 600 }}>About Reclaim</div>
          <div style={{ height: 1, background: "var(--line)" }} />
          {[
            ["Application", "Reclaim for Windows"],
            ["Version", "1.0.0"],
            ["Author", "Animesh Roy (@anir0y)"],
            ["License", "GNU General Public License v3.0"],
            ["Platform", "Windows 10/11 · Tauri v2 (Rust + React)"],
          ].map(([k, v]) => (
            <div key={k} style={{ display: "flex", justifyContent: "space-between", fontSize: 12.5 }}>
              <span style={{ color: "var(--text-2)" }}>{k}</span>
              <span className="mono" style={{ fontWeight: 500 }}>
                {v}
              </span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
