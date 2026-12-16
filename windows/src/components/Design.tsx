import { useEffect, useRef, useState } from "react";
import { Check as CheckIcon, CheckCircle2, RotateCcw, Trash2, X } from "lucide-react";
import { groupColorVar } from "../lib/tauri";
import type { ToastBanner, UsageSlice } from "../types";

export function StorageRing({
  fraction,
  tint,
  size = 70,
  lineWidth = 7.5,
}: {
  fraction: number;
  tint: string;
  size?: number;
  lineWidth?: number;
}) {
  const clamped = Math.max(0, Math.min(1, fraction));
  const r = (size - lineWidth) / 2;
  const c = 2 * Math.PI * r;
  const dash = c * clamped;

  return (
    <div style={{ position: "relative", width: size, height: size, flexShrink: 0 }}>
      <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`}>
        <circle
          cx={size / 2}
          cy={size / 2}
          r={r}
          fill="none"
          stroke="var(--card-hi)"
          strokeWidth={lineWidth}
        />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={r}
          fill="none"
          stroke={tint}
          strokeWidth={lineWidth}
          strokeDasharray={`${dash} ${c}`}
          strokeLinecap="round"
          transform={`rotate(-90 ${size / 2} ${size / 2})`}
          style={{ transition: "stroke-dasharray 380ms ease" }}
        />
      </svg>
      <div
        className="mono"
        style={{
          position: "absolute",
          inset: 0,
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
          fontSize: 13.5,
          fontWeight: 700,
          color: tint,
        }}
      >
        {Math.round(clamped * 100)}%
      </div>
    </div>
  );
}

export function LinearMeter({
  fraction,
  tint,
  height = 6,
}: {
  fraction: number;
  tint: string;
  height?: number;
}) {
  const pct = Math.max(0, Math.min(100, fraction * 100));
  return (
    <div
      style={{
        height,
        borderRadius: height,
        background: "var(--card-hi)",
        overflow: "hidden",
      }}
    >
      <div
        style={{
          width: `${pct}%`,
          height: "100%",
          background: tint,
          borderRadius: height,
          transition: "width 300ms ease",
        }}
      />
    </div>
  );
}

export function StorageBar({
  slices,
  capacity,
  hovered,
  scanning,
  onHover,
  onSelect,
}: {
  slices: UsageSlice[];
  capacity: number;
  hovered: string | null;
  scanning: boolean;
  onHover: (id: string | null) => void;
  onSelect?: (slice: UsageSlice) => void;
}) {
  return (
    <div className="storage-bar-track" onMouseLeave={() => onHover(null)}>
      {slices.map((s) => {
        if (s.bytes <= 0 || capacity <= 0) return null;
        const pct = Math.max(0.5, (s.bytes / capacity) * 100);
        const dim = hovered !== null && hovered !== s.id;
        return (
          <div
            key={s.id}
            className="storage-bar-seg"
            style={{
              width: `${pct}%`,
              background: groupColorVar(s.id),
              opacity: dim ? 0.28 : 1,
            }}
            onMouseEnter={() => onHover(s.id)}
            onClick={() => onSelect?.(s)}
            title={`${s.name}`}
          />
        );
      })}
      {scanning && <div className="storage-bar-shimmer" />}
    </div>
  );
}

export function Tag({ text, color }: { text: string; color: string }) {
  return (
    <span
      className="tag"
      style={{
        color,
        background: `color-mix(in srgb, ${color} 13%, transparent)`,
      }}
    >
      {text}
    </span>
  );
}

export function SectionLabel({ title, value }: { title: string; value?: string }) {
  return (
    <div className="section-label">
      <span>{title}</span>
      {value && (
        <span className="mono" style={{ color: "var(--text-2)", fontWeight: 500 }}>
          {value}
        </span>
      )}
      <div className="section-label-line" />
    </div>
  );
}

export function Check({
  on,
  mixed = false,
  color = "var(--accent)",
  onChange,
}: {
  on: boolean;
  mixed?: boolean;
  color?: string;
  onChange?: () => void;
}) {
  const active = on || mixed;
  return (
    <button
      type="button"
      onClick={(e) => {
        e.stopPropagation();
        onChange?.();
      }}
      aria-checked={mixed ? "mixed" : on}
      role="checkbox"
      style={{
        width: 16,
        height: 16,
        borderRadius: 4.5,
        border: `1.25px solid ${active ? color : "color-mix(in srgb, var(--text-1) 28%, transparent)"}`,
        background: active ? color : "transparent",
        display: "inline-flex",
        alignItems: "center",
        justifyContent: "center",
        cursor: "pointer",
        flexShrink: 0,
        padding: 0,
      }}
    >
      {on ? (
        <CheckIcon size={10.5} strokeWidth={3} color="#ffffff" />
      ) : mixed ? (
        <span style={{ width: 8, height: 2, borderRadius: 1, background: "#ffffff" }} />
      ) : null}
    </button>
  );
}

export function HoldButton({
  title,
  permanent = false,
  durationMs = 1500,
  width = 260,
  disabled = false,
  onConfirm,
}: {
  title: string;
  permanent?: boolean;
  durationMs?: number;
  width?: number;
  disabled?: boolean;
  onConfirm: () => void | Promise<void>;
}) {
  const [phase, setPhase] = useState<"idle" | "pressing" | "working" | "completed">("idle");
  const [progress, setProgress] = useState(0);
  const rafRef = useRef<number | null>(null);
  const startRef = useRef<number>(0);

  const cancel = () => {
    if (rafRef.current) {
      cancelAnimationFrame(rafRef.current);
      rafRef.current = null;
    }
    if (phase === "pressing") {
      setPhase("idle");
      setProgress(0);
    }
  };

  useEffect(() => {
    return () => {
      if (rafRef.current) cancelAnimationFrame(rafRef.current);
    };
  }, []);

  const begin = () => {
    if (disabled || phase === "working" || phase === "completed") return;
    startRef.current = performance.now();
    setPhase("pressing");

    const tick = (now: number) => {
      const elapsed = now - startRef.current;
      const p = Math.min(1, elapsed / durationMs);
      setProgress(p);
      if (p >= 1) {
        rafRef.current = null;
        setPhase("working");
        Promise.resolve(onConfirm()).finally(() => {
          setPhase("completed");
          setProgress(1);
          setTimeout(() => {
            setPhase("idle");
            setProgress(0);
          }, 1600);
        });
      } else {
        rafRef.current = requestAnimationFrame(tick);
      }
    };
    rafRef.current = requestAnimationFrame(tick);
  };

  const remaining = Math.max(0.1, Math.ceil(((1 - progress) * durationMs) / 100) / 10);
  const label =
    phase === "idle"
      ? title
      : phase === "pressing"
        ? `${permanent ? "Deleting in " : "Moving in "}${remaining.toFixed(1)} s`
        : phase === "working"
          ? permanent
            ? "Deleting…"
            : "Moving…"
          : permanent
            ? "Deleted"
            : "Moved to Recycle Bin";

  return (
    <button
      type="button"
      className={`hold-btn ${phase === "pressing" ? "pressing" : ""} ${phase === "completed" ? "completed" : ""}`}
      style={{ width }}
      disabled={disabled || phase === "working"}
      onPointerDown={begin}
      onPointerUp={cancel}
      onPointerLeave={cancel}
      onPointerCancel={cancel}
      title="Hold to confirm. Release early to cancel."
    >
      <div className="hold-btn-fill" style={{ width: `${progress * 100}%` }} />
      <span
        className="hold-btn-label"
        style={{ color: progress > 0.45 ? "#ffffff" : "var(--danger)" }}
      >
        {phase === "completed" ? <CheckCircle2 size={14} /> : <Trash2 size={14} />}
        <span>{label}</span>
      </span>
    </button>
  );
}

export function Working({ status }: { status: string }) {
  return (
    <div
      className="card"
      style={{
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        gap: 10,
        minHeight: 160,
        color: "var(--text-2)",
      }}
    >
      <span className="spinner" />
      <span className="mono" style={{ fontSize: 12 }}>
        {status}
      </span>
    </div>
  );
}

export function EmptyCard({
  icon,
  title,
  subtitle,
  actionLabel,
  onAction,
}: {
  icon: React.ReactNode;
  title: string;
  subtitle?: string;
  actionLabel?: string;
  onAction?: () => void;
}) {
  return (
    <div
      className="card"
      style={{
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        justifyContent: "center",
        gap: 10,
        minHeight: 220,
        textAlign: "center",
      }}
    >
      <div style={{ color: "var(--text-2)" }}>{icon}</div>
      <div style={{ fontSize: 14.5, fontWeight: 600 }}>{title}</div>
      {subtitle && (
        <div style={{ fontSize: 12.5, color: "var(--text-2)", maxWidth: 420 }}>{subtitle}</div>
      )}
      {actionLabel && onAction && (
        <button className="btn btn-primary" style={{ marginTop: 4 }} onClick={onAction}>
          {actionLabel}
        </button>
      )}
    </div>
  );
}

export function Toast({
  banner,
  onDismiss,
  onPutBack,
}: {
  banner: ToastBanner | null;
  onDismiss: () => void;
  onPutBack?: (ids: string[]) => void;
}) {
  if (!banner) return null;
  const trashed = (banner.entries ?? []).filter((e) => e.status === "trashed");

  return (
    <div className="toast-wrap">
      <div className="toast">
        <span
          style={{
            width: 8,
            height: 8,
            borderRadius: 999,
            background: banner.isError ? "var(--review)" : "var(--safe)",
            flexShrink: 0,
          }}
        />
        <span>{banner.message}</span>
        {trashed.length > 0 && onPutBack && (
          <button
            className="btn btn-sm"
            onClick={() => onPutBack(trashed.map((e) => e.id))}
          >
            <RotateCcw size={11} />
            Put Back
          </button>
        )}
        <button className="btn btn-sm btn-icon" onClick={onDismiss} aria-label="Dismiss">
          <X size={12} />
        </button>
      </div>
    </div>
  );
}
