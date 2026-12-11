import { store } from '../store.js';
import { icon, toast } from '../ui.js';
import { esc, num, round, fmt, relDay, addDays, todayKey, clamp, daysBetween } from '../util.js';
import { lineChart } from '../charts.js';
import { openWeightSheet } from './sheets.js';

export function renderBody(state) {
  const series = store.weightSeries(30);
  const latest = store.latestWeight();
  const g = state.goals;
  const water = num(store.day().water);
  const unit = Math.round(g.water / 8);
  const filled = Math.round(water / unit);
  const target = num(state.profile.targetWeight);
  const bmi = latest && state.profile.height ? latest.value / (num(state.profile.height) / 100) ** 2 : null;
  const fatSeries = series.filter((s) => s.bodyFat);

  const delta = series.length >= 2 ? round(series[series.length - 1].value - series[0].value, 1) : null;
  const spanDays = series.length >= 2 ? daysBetween(series[0].key, series[series.length - 1].key) : 0;

  return `<div class="view">
    <section class="card card--weight">
      <div class="card__head">
        <h3>体重</h3>
        <button class="linkbtn" data-weight>${icon('plus', 13)} 记录</button>
      </div>
      <div class="weightrow">
        <div class="weightrow__big">${latest ? round(latest.value, 1) : '—'}<i>kg</i></div>
        <div class="weightrow__side">
          ${delta != null ? `<span class="delta ${delta > 0 ? 'is-up' : 'is-down'}">${delta > 0 ? '+' : ''}${delta}<i>kg / ${spanDays}天</i></span>` : ''}
          <span class="muted">${latest ? `${relDay(latest.key)}记录` : '还没有体重记录'}</span>
          ${bmi ? `<span class="muted">BMI ${round(bmi, 1)}</span>` : ''}
        </div>
      </div>
      ${series.length >= 2 ? lineChart({ values: series, height: 156, goal: target || null, unit: 'kg', color: 'var(--accent)', id: 'wt' }) : '<p class="hint pad">再记录一次体重，就能看到趋势曲线。</p>'}
      <div class="weightfoot">
        <div><span>目标</span><b>${target || '—'} kg</b></div>
        <div><span>距目标</span><b>${latest && target ? (round(latest.value - target, 1) > 0 ? '还差 ' + round(latest.value - target, 1) + ' kg' : '已达成') : '—'}</b></div>
      </div>
    </section>

    ${
      fatSeries.length >= 2
        ? `<section class="card">
        <div class="card__head"><h3>体脂率</h3><span class="kcal-tag">${round(fatSeries[fatSeries.length - 1].bodyFat, 1)}%</span></div>
        ${lineChart({ values: fatSeries.map((x) => ({ key: x.key, value: x.bodyFat })), height: 120, unit: '%', color: 'var(--p-color)', id: 'bf' })}
      </section>`
        : ''
    }

    <section class="card card--water">
      <div class="card__head">
        <h3>饮水</h3>
        <span class="kcal-tag">${water >= g.water ? '已达标 🎉' : `还差 ${fmt(Math.max(0, g.water - water))} ml`}</span>
      </div>
      <div class="watertop">
        <div class="watertop__num">${fmt(water)}<i>/ ${fmt(g.water)} ml</i></div>
        <div class="watertop__btns">
          <button class="iconbtn iconbtn--filled" data-water-add="-250">−</button>
          <button class="iconbtn iconbtn--filled" data-water-add="250">${icon('plus', 17)}</button>
        </div>
      </div>
      <div class="cups">
        ${Array.from({ length: 8 }, (_, i) => {
          const on = i < filled;
          return `<button class="cup ${on ? 'is-on' : ''}" data-cup="${i + 1}" aria-label="第 ${i + 1} 杯">
          ${icon('droplet', 20)}
          <span>${(i + 1) * unit}</span>
        </button>`;
        }).join('')}
      </div>
      <p class="hint">点水杯快速打卡，每杯约 ${unit} ml。</p>
    </section>

    <section class="card">
      <div class="card__head"><h3>身体数据</h3></div>
      <div class="kv">
        <div><span>身高</span><b>${state.profile.height} cm</b></div>
        <div><span>年龄</span><b>${state.profile.age} 岁</b></div>
        <div><span>目标体重</span><b>${state.profile.targetWeight} kg</b></div>
        <div><span>每日饮水目标</span><b>${fmt(g.water)} ml</b></div>
      </div>
      <button class="btn btn--soft btn--block" data-weight style="margin-top:14px">${icon('scale', 16)} 记录今天的体重 / 体脂</button>
    </section>
  </div>`;
}

export function bindBody(root) {
  root.querySelectorAll('[data-weight]').forEach((b) => b.addEventListener('click', openWeightSheet));
  root.querySelectorAll('[data-water-add]').forEach((b) =>
    b.addEventListener('click', () => {
      store.setWater(num(store.day().water) + Number(b.dataset.waterAdd));
    }),
  );
  root.querySelectorAll('[data-cup]').forEach((b) =>
    b.addEventListener('click', () => {
      const g = store.state.goals.water;
      const unit = Math.round(g / 8);
      const idx = Number(b.dataset.cup);
      const cur = num(store.day().water);
      const next = idx * unit;
      store.setWater(cur >= next ? (idx - 1) * unit : next);
    }),
  );
}
