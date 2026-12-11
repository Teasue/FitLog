import { smoothPath, shortDate, num, clamp } from './util.js';

const W = 340;

function domain(values, goal) {
  const vs = values.map((v) => num(v.value)).filter((v) => Number.isFinite(v));
  if (goal != null && Number.isFinite(goal)) vs.push(goal);
  if (!vs.length) return [0, 1];
  let lo = Math.min(...vs);
  let hi = Math.max(...vs);
  if (hi - lo < 1e-6) {
    lo -= 1;
    hi += 1;
  }
  const pad = (hi - lo) * 0.16;
  return [lo - pad, hi + pad];
}

export function lineChart({
  values = [],
  height = 150,
  color = 'var(--accent)',
  goal = null,
  decimals = 1,
  showArea = true,
  showAxis = true,
  unit = '',
  id = '',
}) {
  if (!values.length) return `<div class="chart-empty" style="height:${height}px">还没有数据</div>`;
  const padL = 10;
  const padR = 34;
  const padT = 16;
  const padB = showAxis ? 22 : 10;
  const [lo, hi] = domain(values, goal);
  const innerW = W - padL - padR;
  const innerH = height - padT - padB;
  const n = values.length;
  const x = (i) => padL + (n === 1 ? innerW / 2 : (i / (n - 1)) * innerW);
  const y = (v) => padT + (1 - (num(v) - lo) / (hi - lo)) * innerH;

  const pts = values.map((v, i) => [x(i), y(v.value)]);
  const line = smoothPath(pts);
  const area = `${line} L${pts[pts.length - 1][0]},${padT + innerH} L${pts[0][0]},${padT + innerH} Z`;
  const gid = 'g' + (id || Math.random().toString(36).slice(2, 7));
  const last = values[values.length - 1];
  const first = values[0];

  const goalY = goal != null && Number.isFinite(goal) ? y(goal) : null;

  return `<div class="chart" style="--h:${height}px">
  <svg viewBox="0 0 ${W} ${height}" width="100%" height="${height}" preserveAspectRatio="none" role="img">
    <defs>
      <linearGradient id="${gid}" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="${color}" stop-opacity=".34"/>
        <stop offset="100%" stop-color="${color}" stop-opacity="0"/>
      </linearGradient>
    </defs>
    ${showAxis ? `<line x1="${padL}" y1="${padT + innerH}" x2="${W - padR}" y2="${padT + innerH}" stroke="var(--sep)" stroke-width="1" vector-effect="non-scaling-stroke"/>` : ''}
    ${
      goalY != null
        ? `<line x1="${padL}" y1="${goalY}" x2="${W - padR}" y2="${goalY}" stroke="var(--text3)" stroke-width="1" stroke-dasharray="4 5" vector-effect="non-scaling-stroke"/>
           <text x="${W - padR + 5}" y="${goalY + 3.5}" class="chart-axis" fill="var(--text3)">目标</text>`
        : ''
    }
    ${showArea ? `<path d="${area}" fill="url(#${gid})"/>` : ''}
    <path d="${line}" fill="none" stroke="${color}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" vector-effect="non-scaling-stroke"/>
    ${pts
      .map(
        (p, i) =>
          `<circle cx="${p[0]}" cy="${p[1]}" r="${i === pts.length - 1 ? 4.4 : 2.2}" fill="${i === pts.length - 1 ? color : 'var(--card)'}" stroke="${color}" stroke-width="${i === pts.length - 1 ? 2.4 : 1.6}" vector-effect="non-scaling-stroke"/>`,
      )
      .join('')}
    ${showAxis ? `<text x="${padL}" y="${height - 5}" class="chart-axis" fill="var(--text3)">${shortDate(first.key || '')}</text>` : ''}
    ${showAxis ? `<text x="${W - padR}" y="${height - 5}" class="chart-axis" text-anchor="end" fill="var(--text3)">${shortDate(last.key || '')}</text>` : ''}
  </svg>
  <div class="chart__readout">
    <span class="chart__now" style="color:${color}">${Number(last.value).toFixed(decimals)}<i>${unit}</i></span>
  </div>
</div>`;
}

export function barChart({ values = [], height = 150, color = 'var(--accent)', goal = null, showAxis = true, unit = '', decimals = 0 }) {
  if (!values.length) return `<div class="chart-empty" style="height:${height}px">还没有数据</div>`;
  const padL = 6;
  const padR = 10;
  const padT = 16;
  const padB = showAxis ? 22 : 8;
  const n = values.length;
  const [lo, hi] = [0, Math.max(domain(values.map((v) => v.value), null)[1], goal || 0) * 1.02];
  const innerW = W - padL - padR;
  const innerH = height - padT - padB;
  const slot = innerW / n;
  const bw = Math.min(26, slot * 0.58);
  const y = (v) => padT + (1 - num(v) / hi) * innerH;
  const goalY = goal ? y(goal) : null;
  const labelEvery = Math.ceil(n / 7);

  return `<div class="chart" style="--h:${height}px">
  <svg viewBox="0 0 ${W} ${height}" width="100%" height="${height}" preserveAspectRatio="none" role="img">
    <line x1="${padL}" y1="${padT + innerH}" x2="${W - padR}" y2="${padT + innerH}" stroke="var(--sep)" stroke-width="1" vector-effect="non-scaling-stroke"/>
    ${
      goalY != null
        ? `<line x1="${padL}" y1="${goalY}" x2="${W - padR}" y2="${goalY}" stroke="var(--text3)" stroke-width="1" stroke-dasharray="4 5" vector-effect="non-scaling-stroke"/>`
        : ''
    }
    ${values
      .map((v, i) => {
        const val = num(v.value);
        const h = Math.max(val > 0 ? 3 : 2, innerH - (y(val) - padT));
        const cx = padL + slot * i + slot / 2;
        const isLast = i === n - 1;
        return `<rect class="bar ${isLast ? 'bar--now' : ''} ${val > 0 ? '' : 'bar--empty'}" x="${cx - bw / 2}" y="${padT + innerH - h}" width="${bw}" height="${h}" rx="${Math.min(5, bw / 2)}" fill="${color}" vector-effect="non-scaling-stroke"/>`;
      })
      .join('')}
    ${values
      .map((v, i) =>
        showAxis && (n - 1 - i) % labelEvery === 0
          ? `<text x="${padL + slot * i + slot / 2}" y="${height - 5}" text-anchor="middle" class="chart-axis" fill="var(--text3)">${shortDate(v.key || '')}</text>`
          : '',
      )
      .join('')}
  </svg>
</div>`;
}

export function sparkline({ values = [], width = 96, height = 32, color = 'var(--accent)' }) {
  const vs = values.map((v) => num(v.value ?? v));
  if (vs.length < 2) return `<div class="spark" style="width:${width}px;height:${height}px"></div>`;
  const lo = Math.min(...vs);
  const hi = Math.max(...vs);
  const span = hi - lo || 1;
  const pts = vs.map((v, i) => [(i / (vs.length - 1)) * (width - 4) + 2, height - 3 - ((v - lo) / span) * (height - 6)]);
  return `<svg class="spark" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}" fill="none" aria-hidden="true">
    <path d="${smoothPath(pts)}" stroke="${color}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
  </svg>`;
}

export function progressRingPct(v, max) {
  return max > 0 ? clamp((v / max) * 100, 0, 100) : 0;
}
