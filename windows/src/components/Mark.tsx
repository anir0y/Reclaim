export function ReclaimMark({ size = 17, color = "#ffffff" }: { size?: number; color?: string }) {
  // Exact geometric port of Sources/ReclaimApp/Design/Mark.swift
  const d = 100;
  const cx = 50;
  const cy = 50;
  const outerR = d * 0.44;
  const innerR = d * 0.27;
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const startRad = toRad(-55);
  const endRad = toRad(225);

  const ox1 = cx + Math.cos(startRad) * outerR;
  const oy1 = cy + Math.sin(startRad) * outerR;
  const ox2 = cx + Math.cos(endRad) * outerR;
  const oy2 = cy + Math.sin(endRad) * outerR;

  const ix1 = cx + Math.cos(endRad) * innerR;
  const iy1 = cy + Math.sin(endRad) * innerR;
  const ix2 = cx + Math.cos(startRad) * innerR;
  const iy2 = cy + Math.sin(startRad) * innerR;

  const arcPath = [
    `M ${ox1.toFixed(2)} ${oy1.toFixed(2)}`,
    `A ${outerR} ${outerR} 0 1 1 ${ox2.toFixed(2)} ${oy2.toFixed(2)}`,
    `L ${ix1.toFixed(2)} ${iy1.toFixed(2)}`,
    `A ${innerR} ${innerR} 0 1 0 ${ix2.toFixed(2)} ${iy2.toFixed(2)}`,
    "Z",
  ].join(" ");

  const midR = (outerR + innerR) * 0.5;
  const tipX = cx + Math.cos(startRad - 0.34) * (midR * 1.04);
  const tipY = cy + Math.sin(startRad - 0.34) * (midR * 1.04);
  const outX = cx + Math.cos(startRad + 0.08) * (outerR + d * 0.08);
  const outY = cy + Math.sin(startRad + 0.08) * (outerR + d * 0.08);
  const inX = cx + Math.cos(startRad + 0.08) * (innerR - d * 0.06);
  const inY = cy + Math.sin(startRad + 0.08) * (innerR - d * 0.06);

  const headPath = `M ${tipX.toFixed(2)} ${tipY.toFixed(2)} L ${outX.toFixed(2)} ${outY.toFixed(2)} L ${inX.toFixed(2)} ${inY.toFixed(2)} Z`;

  return (
    <svg width={size} height={size} viewBox="0 0 100 100" fill="none" aria-hidden="true">
      <path d={arcPath} fill={color} />
      <path d={headPath} fill={color} />
      <circle cx={cx} cy={cy} r={d * 0.105} fill={color} />
    </svg>
  );
}

export function GitHubIcon({ size = 16 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
      <path d="M12 1.5C6.1 1.5 1.5 6.2 1.5 12.1c0 4.7 3 8.6 7.2 10 .5.1.7-.2.7-.6v-2.1c-2.9.6-3.5-1.2-3.5-1.2-.5-1.1-1.1-1.4-1.1-1.4-.9-.6.1-.6.1-.6 1 .1 1.5 1 1.5 1 .9 1.5 2.3 1.1 2.9.8.1-.7.4-1.1.7-1.4-2.4-.3-4.8-1.2-4.8-5.3 0-1.2.4-2.1 1.1-2.9-.1-.3-.5-1.4.1-2.9 0 0 .9-.3 2.9 1.1.9-.2 1.9-.4 2.9-.4s2 .1 2.9.4c2-1.4 2.9-1.1 2.9-1.1.6 1.5.2 2.6.1 2.9.7.8 1.1 1.7 1.1 2.9 0 4.1-2.4 5-4.8 5.3.4.3.7 1 .7 2v2c0 .4.2.7.7.6 4.2-1.4 7.2-5.3 7.2-10C22.5 6.2 17.9 1.5 12 1.5z" />
    </svg>
  );
}

export function XBrandIcon({ size = 15 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
      <path d="M18.24 2.25h3.31l-7.22 8.26 8.5 11.24h-6.66l-5.21-6.82-5.97 6.82H1.68l7.73-8.84L1.25 2.25h6.83l4.71 6.23 5.45-6.23zm-1.16 17.52h1.84L7.08 4.13H5.12l11.96 15.64z" />
    </svg>
  );
}
