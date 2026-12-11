import { store } from '../store.js';
import { ring, icon, macroBar, toast } from '../ui.js';
import { go } from '../nav.js';
import { esc, num, round, fmt, durationText, timeHM, weekdayCN, parseKey, clamp } from '../util.js';
import { MEAL_SLOTS } from '../data.js';
import { openAddFood } from './foodsheet.js';
import { openAnalysisSheet, openSettingsSheet, openWeightSheet } from './sheets.js';
import { todayFocus, analyze } from '../coach.js';

function greeting() {
  const h = new Date().getHours();
  if (h < 6) return '夜深了';
  if (h < 11) return '早上好';
  if (h < 14) return '中午好';
  if (h < 18) return '下午好';
  return '晚上好';
}

export function renderToday(state) {
  const t = store.nutrition();
  const g = state.goals;
  const water = num(store.day().water);
  const left = Math.round(g.kcal - t.kcal);
  const over = left < 0;
  const workouts = store.workouts();
  const stats = store.dayWorkoutStats();
  const weight = store.latestWeight();
  const streak = store.streak();
  const name = state.profile.name ? `，${state.profile.name}` : '';
  const focus = todayFocus(state);
  const a = analyze(state);

  const mealRows = MEAL_SLOTS.map((slot) => {
    const items = store.meals().filter((m) => m.slot === slot.id);
    const kcal = Math.round(items.reduce((s, m) => s + num(m.kcal), 0));
    return `<button class="mealrow" data-add-meal="${slot.id}">
      <span class="mealrow__ic">${icon(slot.icon, 19)}</span>
      <span class="mealrow__body">
        <span class="mealrow__title">${slot.label}</span>
        <span class="mealrow__items">${items.length ? esc(items.map((m) => m.name).join('、')) : '点击添加食物'}</span>
      </span>
      <span class="mealrow__kcal">${kcal ? `<b>${kcal}</b> kcal` : ''}</span>
      <span class="mealrow__plus">${icon('plus', 18)}</span>
    </button>`;
  }).join('');

  return `<div class="view">
    <section class="hero">
      <div class="hero__glow"></div>
      <div class="hero__top">
        <div>
          <div class="hero__label">${greeting()}${esc(name)}</div>
          <div class="hero__title">今天的目标</div>
        </div>
        ${streak > 0 ? `<div class="chip chip--ghost chip--tiny">${icon('flame', 13)} 连续 ${streak} 天</div>` : ''}
      </div>
      <div class="hero__body">
        ${ring({
          value: Math.min(t.kcal, g.kcal),
          max: g.kcal,
          size: 138,
          stroke: 11,
          color: over ? 'var(--danger)' : 'var(--accent)',
          track: 'rgba(255,255,255,.14)',
          center: `<span class="hero__num">${over ? '+' : fmt(Math.abs(left))}</span>`,
          sub: over ? 'kcal 超出' : 'kcal 剩余',
        })}
        <div class="hero__side">
          <div class="hero__intake"><b>${fmt(t.kcal)}</b> / ${fmt(g.kcal)} kcal 已摄入</div>
          ${macroBar({ label: '蛋白质', value: t.p, max: g.protein, color: 'var(--p-color)' })}
          ${macroBar({ label: '碳水', value: t.c, max: g.carbs, color: 'var(--c-color)' })}
          ${macroBar({ label: '脂肪', value: t.f, max: g.fat, color: 'var(--f-color)' })}
        </div>
      </div>
    </section>

    <div class="quickgrid">
      <button class="quick" data-add-meal="${MEAL_SLOTS[0].id}">
        <span class="quick__ic" style="--q:#FF7A45">${icon('bowl', 20)}</span>
        <span class="quick__label">记饮食</span>
      </button>
      <button class="quick" data-start>
        <span class="quick__ic" style="--q:#FF5C7A">${icon('play', 20)}</span>
        <span class="quick__label">开始训练</span>
      </button>
      <button class="quick" data-water>
        <span class="quick__ic" style="--q:#38BDF8">${icon('droplet', 20)}</span>
        <span class="quick__label">喝水 +250</span>
      </button>
      <button class="quick" data-weight>
        <span class="quick__ic" style="--q:#A78BFA">${icon('scale', 20)}</span>
        <span class="quick__label">称体重</span>
      </button>
    </div>

    <button class="aicard" data-analysis>
      <div class="aicard__head">
        <span class="aicard__badge">${icon('sparkles', 15)} AI 教练</span>
        ${a.summary.loggedDays === 0 ? `<span class="aicard__pill">等待数据</span>` : `<span class="aicard__score">${a.score}<i>分</i></span>`}
      </div>
      <p class="aicard__text">${esc(
        a.summary.loggedDays === 0
          ? '记录第一餐和第一次训练，这里会给出热量、蛋白质、训练量和体重趋势的每周分析。'
          : focus.join(' · '),
      )}</p>
      <span class="aicard__more">${a.summary.loggedDays === 0 ? '看看能分析什么' : '查看本周分析'} ${icon('chevron', 14)}</span>
    </button>

    <section class="card">
      <div class="card__head">
        <h3>今日饮食</h3>
        <button class="linkbtn" data-go="diet">详情 ${icon('chevron', 13)}</button>
      </div>
      <div class="meals">${mealRows}</div>
    </section>

    <section class="card">
      <div class="card__head">
        <h3>今日训练</h3>
        <button class="linkbtn" data-go="train">训练库 ${icon('chevron', 13)}</button>
      </div>
      ${
        workouts.length
          ? `<div class="wklist">${workouts
              .map(
                (w) => `<div class="wkrow">
            <span class="wkrow__ic">${icon('dumbbell', 18)}</span>
            <div class="wkrow__body">
              <div class="wkrow__name">${esc(w.name)}</div>
              <div class="wkrow__meta">${timeHM(w.start)} · ${durationText((w.end - w.start) / 1000)} · ${(w.sets || []).length} 组</div>
            </div>
            <div class="wkrow__vol">${fmt(store.volume(w))}<i>kg</i></div>
          </div>`,
              )
              .join('')}</div>`
          : `<div class="card__empty">
              <p>还没有训练记录，今天练一节？</p>
              <button class="btn btn--primary btn--sm" data-start>${icon('play', 15)} 开始训练</button>
            </div>`
      }
    </section>

    <div class="minirow">
      <div class="mini">
        <span class="mini__label">${icon('droplet', 14)} 饮水</span>
        <span class="mini__value">${fmt(water)}<i>/ ${fmt(g.water)} ml</i></span>
        <div class="mini__bar"><div style="width:${clamp((water / g.water) * 100, 0, 100)}%;background:#38BDF8"></div></div>
      </div>
      <div class="mini">
        <span class="mini__label">${icon('scale', 14)} 体重</span>
        <span class="mini__value">${weight ? round(weight.value, 1) : '—'}<i>kg</i></span>
        <div class="mini__foot">${
          weight && num(state.profile.targetWeight)
            ? round(weight.value - num(state.profile.targetWeight), 1) > 0
              ? `距目标 ${round(weight.value - num(state.profile.targetWeight), 1)} kg`
              : '已达成目标 🎉'
            : '记录后查看趋势'
        }</div>
      </div>
    </div>
    <button class="ghostbtn" data-settings>${icon('gear', 16)} 设置与目标</button>
  </div>`;
}

export function bindToday(root, state) {
  root.querySelectorAll('[data-add-meal]').forEach((b) => b.addEventListener('click', () => openAddFood(b.dataset.addMeal)));
  root.querySelectorAll('[data-start]').forEach((b) =>
    b.addEventListener('click', () => {
      const tpl = state.templates[0];
      if (!tpl) return toast('先创建一个训练模板', { tone: 'warn' });
      store.startSession(tpl);
      go('session');
    }),
  );
  root.querySelector('[data-water]')?.addEventListener('click', () => {
    store.setWater(num(store.day().water) + 250);
    toast('+250 ml', { tone: 'success' });
  });
  root.querySelector('[data-weight]')?.addEventListener('click', openWeightSheet);
  root.querySelector('[data-analysis]')?.addEventListener('click', openAnalysisSheet);
  root.querySelector('[data-settings]')?.addEventListener('click', openSettingsSheet);
  root.querySelectorAll('[data-go]').forEach((b) => b.addEventListener('click', () => go(b.dataset.go)));
}
