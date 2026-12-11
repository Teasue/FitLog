import { store } from '../store.js';
import { icon, toast } from '../ui.js';
import { esc, num, round, fmt, addDays, todayKey, clamp, parseKey, weekdayCN, relDay, shortDate } from '../util.js';
import { MEAL_SLOTS } from '../data.js';
import { openAddFood, openEditMealItem } from './foodsheet.js';
import { refresh } from '../nav.js';

let viewKey = todayKey();

export function resetDietDay() {
  viewKey = todayKey();
}

export function renderDiet(state) {
  const key = viewKey;
  const isToday = key === todayKey();
  const t = store.nutrition(key);
  const g = state.goals;
  const meals = store.meals(key);
  const kcalP = (t.p * 4 * 100) / Math.max(t.kcal, 1);
  const kcalC = (t.c * 4 * 100) / Math.max(t.kcal, 1);
  const kcalF = (t.f * 9 * 100) / Math.max(t.kcal, 1);
  const prevKey = addDays(key, -1);
  const prevMeals = store.meals(prevKey);
  const left = Math.round(g.kcal - t.kcal);
  const d = parseKey(key);

  const slotHtml = MEAL_SLOTS.map((slot) => {
    const items = meals.filter((m) => m.slot === slot.id);
    const kcal = Math.round(items.reduce((s, m) => s + num(m.kcal), 0));
    return `<section class="card card--meal">
      <div class="card__head">
        <h3><span class="mealhead__ic">${icon(slot.icon, 17)}</span>${slot.label}</h3>
        <div class="card__headright">
          <span class="kcal-tag ${kcal ? '' : 'is-empty'}">${kcal ? kcal + ' kcal' : '未记录'}</span>
          <button class="iconbtn iconbtn--sm iconbtn--filled" data-add="${slot.id}" aria-label="添加">${icon('plus', 17)}</button>
        </div>
      </div>
      ${
        items.length
          ? `<div class="foodlist">${items
              .map(
                (m) => `<button class="fooditem" data-edit="${m.id}" data-slot="${slot.id}">
            <div class="fooditem__main">
              <span class="fooditem__name">${esc(m.name)}</span>
              <span class="fooditem__meta">${m.grams ? round(m.grams, 0) + 'g · ' : ''}蛋白 ${round(m.p, 1)} · 碳水 ${round(m.c, 1)} · 脂肪 ${round(m.f, 1)}</span>
            </div>
            <span class="fooditem__kcal">${Math.round(m.kcal)}</span>
          </button>`,
              )
              .join('')}</div>`
          : `<button class="addslot" data-add="${slot.id}">${icon('plus', 15)} 添加${slot.label}</button>`
      }
    </section>`;
  }).join('');

  return `<div class="view">
    <div class="datebar">
      <button class="datebar__btn" data-day="-1" aria-label="前一天">${icon('back', 16)}</button>
      <div class="datebar__center">
        <b>${isToday ? '今天' : relDay(key)}</b>
        <span>${d.getMonth() + 1}月${d.getDate()}日 · ${weekdayCN(key)}${isToday ? '' : ' · 补记'}</span>
      </div>
      <button class="datebar__btn" data-day="1" aria-label="后一天" ${isToday ? 'disabled' : ''}>${icon('chevron', 16)}</button>
    </div>

    <section class="card card--summary">
      <div class="sumrow">
        <div>
          <div class="sumrow__label">${isToday ? '今日摄入' : '当日摄入'}</div>
          <div class="sumrow__big">${fmt(t.kcal)}<i>kcal</i></div>
        </div>
        <div class="sumrow__right">
          <div class="sumrow__left ${left < 0 ? 'is-over' : ''}">${left >= 0 ? '还可摄入 ' + fmt(left) : '超出 ' + fmt(-left)} kcal</div>
          <div class="sumrow__goal">目标 ${fmt(g.kcal)} kcal</div>
        </div>
      </div>
      <div class="stackbar">
        <div style="width:${clamp(kcalP, 0, 100)}%;background:var(--p-color)"></div>
        <div style="width:${clamp(kcalC, 0, 100)}%;background:var(--c-color)"></div>
        <div style="width:${clamp(kcalF, 0, 100)}%;background:var(--f-color)"></div>
      </div>
      <div class="macrogrid">
        <div class="macrogrid__item"><span>蛋白质</span><b>${round(t.p, 0)}<i>/${g.protein}g</i></b><em style="color:var(--p-color)">${Math.round((t.p / g.protein) * 100)}%</em></div>
        <div class="macrogrid__item"><span>碳水</span><b>${round(t.c, 0)}<i>/${g.carbs}g</i></b><em style="color:var(--c-color)">${Math.round((t.c / g.carbs) * 100)}%</em></div>
        <div class="macrogrid__item"><span>脂肪</span><b>${round(t.f, 0)}<i>/${g.fat}g</i></b><em style="color:var(--f-color)">${Math.round((t.f / g.fat) * 100)}%</em></div>
      </div>
    </section>

    ${
      !meals.length && prevMeals.length
        ? `<button class="btn btn--soft btn--block copyday" data-copy>${icon('copy', 16)} 复制${isToday ? '昨天' : shortDate(prevKey)}的 ${prevMeals.length} 条记录</button>`
        : ''
    }

    ${slotHtml}

    ${meals.length ? `<button class="btn btn--soft btn--block" data-custom style="margin-top:4px">${icon('plus', 16)} 添加自定义食物</button>` : ''}
  </div>`;
}

export function bindDiet(root, state) {
  root.querySelectorAll('[data-add]').forEach((b) => b.addEventListener('click', () => openAddFood(b.dataset.add, { key: viewKey })));
  root.querySelectorAll('[data-edit]').forEach((b) =>
    b.addEventListener('click', () => {
      const item = store.meals(viewKey).find((m) => m.id === b.dataset.edit);
      if (item) openEditMealItem(b.dataset.slot, item, viewKey);
    }),
  );
  root.querySelector('[data-custom]')?.addEventListener('click', () => openAddFood('snack', { key: viewKey }));
  root.querySelectorAll('[data-day]').forEach((b) =>
    b.addEventListener('click', () => {
      const next = addDays(viewKey, Number(b.dataset.day));
      if (next > todayKey()) return;
      viewKey = next;
      refresh();
    }),
  );
  root.querySelector('[data-copy]')?.addEventListener('click', () => {
    const items = store.meals(addDays(viewKey, -1));
    if (!items.length) return;
    store.commit(() => {
      const d = store.ensureDay(viewKey);
      items.forEach((m) => d.meals.push({ ...m, id: 'm_' + Math.random().toString(36).slice(2, 9), time: Date.now() }));
    }, 'diet');
    toast(`已复制 ${items.length} 条记录`, { tone: 'success' });
  });
}
