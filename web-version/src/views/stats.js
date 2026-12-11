import { store } from '../store.js';
import { icon, statTile } from '../ui.js';
import { fmt, round } from '../util.js';
import { barChart } from '../charts.js';
import { buildSummary } from '../coach.js';

let span = 7;

export function renderStats(state) {
  const s = buildSummary(state, span);
  const g = state.goals;
  const series = store.lastNDays(span).map((k) => ({ key: k, value: store.nutrition(k).kcal }));

  const pPct = Math.round((s.pAvg / g.protein) * 100);
  const cPct = Math.round((s.cAvg / g.carbs) * 100);
  const fPct = Math.round((s.fAvg / g.fat) * 100);

  return `<div class="view">
    <div class="seg seg--full">
      ${[7, 30, 90].map((n) => `<button class="seg__item ${span === n ? 'is-on' : ''}" data-span="${n}">近 ${n} 天</button>`).join('')}
    </div>

    <section class="card">
      <div class="card__head">
        <h3>热量趋势</h3>
        <span class="kcal-tag">平均 ${fmt(s.kcalAvg)} kcal</span>
      </div>
      ${barChart({ values: series, height: 168, goal: g.kcal, color: 'var(--accent)' })}
      <div class="legend">
        <span><i style="background:var(--accent)"></i>每日摄入</span>
        <span><i class="dash"></i>目标 ${fmt(g.kcal)}</span>
      </div>
    </section>

    <div class="tilegrid">
      ${statTile({ label: '平均热量', value: fmt(s.kcalAvg), unit: 'kcal', foot: `记录 ${s.loggedDays} 天` })}
      ${statTile({ label: '平均蛋白', value: round(s.pAvg, 0), unit: 'g', foot: `${pPct}% 目标` })}
      ${statTile({ label: '训练次数', value: s.trainingDays, unit: '次', foot: `目标 ${s.weeklyTarget} 次` })}
      ${statTile({ label: '训练容量', value: fmt(s.volume), unit: 'kg', foot: s.prevVolume ? `上期 ${fmt(s.prevVolume)}` : '总吨位' })}
    </div>

    <section class="card">
      <div class="card__head"><h3>宏量营养结构</h3></div>
      <div class="macrostats">
        ${[
          ['蛋白质', s.pAvg, g.protein, 'var(--p-color)', pPct],
          ['碳水', s.cAvg, g.carbs, 'var(--c-color)', cPct],
          ['脂肪', s.fAvg, g.fat, 'var(--f-color)', fPct],
        ]
          .map(
            ([label, val, max, color, p]) => `<div class="macrostats__row">
          <span class="macrostats__label">${label}</span>
          <div class="macrostats__track"><div style="width:${Math.min(100, p)}%;background:${color}"></div></div>
          <span class="macrostats__val">${round(val, 0)}<i>/${max}g</i></span>
        </div>`,
          )
          .join('')}
      </div>
      <p class="hint">按近 ${span} 天有记录的 ${s.loggedDays} 天计算平均值。</p>
    </section>

    <section class="card">
      <div class="card__head"><h3>达标情况</h3></div>
      <div class="checklist">
        <div class="checklist__row"><span>${icon('bolt', 16)} 蛋白质达标</span><b>${s.proteinHit} 天</b></div>
        <div class="checklist__row"><span>${icon('flame', 16)} 热量在目标 ±10%</span><b>${s.kcalHit} 天</b></div>
        <div class="checklist__row"><span>${icon('droplet', 16)} 饮水达标</span><b>${s.waterDays} 天</b></div>
        <div class="checklist__row"><span>${icon('dumbbell', 16)} 完成训练</span><b>${s.trainingDays} 天</b></div>
        <div class="checklist__row"><span>${icon('calendar', 16)} 有记录</span><b>${s.loggedDays} / ${span} 天</b></div>
      </div>
    </section>

    <section class="card">
      <div class="card__head"><h3>体重变化</h3><span class="kcal-tag">${s.weightLast ?? '—'} kg</span></div>
      ${
        s.weightDelta != null
          ? `<div class="bigdelta ${s.weightDelta > 0 ? 'is-up' : 'is-down'}">${s.weightDelta > 0 ? '+' : ''}${s.weightDelta}<i>kg</i><span>近 ${span} 天</span></div>
             <p class="hint">目标体重 ${s.targetWeight ?? '—'} kg。体重按天波动 1–2 kg 属正常，关注 7 天平均趋势。</p>`
          : `<p class="hint">这个周期内体重记录不足，去「身体」页记录一下吧。</p>`
      }
    </section>
  </div>`;
}

export function bindStats(root) {
  root.querySelectorAll('[data-span]').forEach((b) =>
    b.addEventListener('click', () => {
      span = Number(b.dataset.span);
      root.dispatchEvent(new CustomEvent('refresh', { bubbles: true }));
    }),
  );
}
