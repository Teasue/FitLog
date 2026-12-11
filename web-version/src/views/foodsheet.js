import { store } from '../store.js';
import { MEAL_SLOTS } from '../data.js';
import { openSheet, closeSheet, toast, icon, confirmDialog, emptyState } from '../ui.js';
import { esc, num, round, uid, clamp, todayKey } from '../util.js';

const macroLine = (f) =>
  `蛋白 ${round(f.p, 1)}g · 碳水 ${round(f.c, 1)}g · 脂肪 ${round(f.f, 1)}g`;

function foodRow(food, { fav }) {
  return `<div class="food-row" data-food="${food.id}">
    <div class="food-row__main">
      <div class="food-row__name">${esc(food.name)}</div>
      <div class="food-row__meta">每 100${food.name.includes('咖啡') || food.name.includes('奶') || food.name.includes('可乐') || food.name.includes('啤酒') || food.name.includes('豆浆') ? 'ml' : 'g'} · ${macroLine(food)}</div>
    </div>
    <div class="food-row__side">
      <div class="food-row__kcal">${Math.round(food.kcal)}<i>kcal</i></div>
      <button class="star ${fav ? 'is-on' : ''}" data-fav="${food.id}" aria-label="收藏">${icon('star', 16)}</button>
    </div>
  </div>`;
}

export function openAddFood(slot, { food: presetFood = null, item: existingItem = null, key = todayKey() } = {}) {
  const slotInfo = MEAL_SLOTS.find((s) => s.id === slot) || MEAL_SLOTS[0];
  const sheet = openSheet({
    title: `添加到${slotInfo.label}`,
    subtitle: slotInfo.hint,
    size: 'tall',
    content: '<div class="sheet-pad" data-body></div>',
  });
  const panel = sheet.wrap.querySelector('.sheet__body');
  const titleEl = sheet.wrap.querySelector('.sheet__title');
  let tab = 'fav';
  let query = '';

  const setTitle = (t, sub = '') => {
    if (titleEl) titleEl.textContent = t;
    const s = sheet.wrap.querySelector('.sheet__sub');
    if (s) s.textContent = sub;
  };

  function listFoods() {
    const s = store.state;
    const q = query.trim().toLowerCase();
    let list = s.foods.slice();
    if (q) list = list.filter((f) => f.name.toLowerCase().includes(q));
    else if (tab === 'fav') list = s.favorites.map((id) => s.foods.find((f) => f.id === id)).filter(Boolean);
    else if (tab === 'recent') list = s.recent.map((id) => s.foods.find((f) => f.id === id)).filter(Boolean);
    return { list, total: s.foods.length };
  }

  function paintRows() {
    const { list } = listFoods();
    const host = panel.querySelector('[data-list]');
    if (!host) return;
    host.innerHTML = list.length
      ? list.map((f) => foodRow(f, { fav: store.state.favorites.includes(f.id) })).join('')
      : emptyState({
          iconName: 'search',
          title: query ? '没有找到这个食物' : tab === 'fav' ? '还没有常用食物' : '还没有最近记录',
          text: query ? '换个关键词，或点下方「自定义食物」手动录入。' : '点食物右侧的星标即可加入常用。',
        });

    host.querySelectorAll('[data-food]').forEach((row) =>
      row.addEventListener('click', (e) => {
        if (e.target.closest('[data-fav]')) return;
        const food = store.state.foods.find((f) => f.id === row.dataset.food);
        if (food) renderQuantity(food);
      }),
    );
    host.querySelectorAll('[data-fav]').forEach((b) =>
      b.addEventListener('click', (e) => {
        e.stopPropagation();
        store.toggleFavorite(b.dataset.fav);
        renderList();
      }),
    );
  }

  function renderList() {
    setTitle(`添加到${slotInfo.label}`, slotInfo.hint);
    const s = store.state;
    panel.innerHTML = `<div class="sheet-pad">
      <div class="search">
        ${icon('search', 18)}
        <input id="food-search" type="search" placeholder="搜索食物，如 鸡胸肉" value="${esc(query)}" autocomplete="off" enterkeyhint="search">
      </div>
      <div class="chips">
        <button class="chip ${tab === 'fav' ? 'is-on' : ''}" data-tab="fav">常用</button>
        <button class="chip ${tab === 'recent' ? 'is-on' : ''}" data-tab="recent">最近</button>
        <button class="chip ${tab === 'all' ? 'is-on' : ''}" data-tab="all">全部 ${s.foods.length}</button>
      </div>
      <div class="food-list" data-list></div>
      <button class="btn btn--soft btn--block" data-custom style="margin-top:14px">${icon('plus', 18)} 自定义食物</button>
    </div>`;

    paintRows();

    const input = panel.querySelector('#food-search');
    input.addEventListener('input', (e) => {
      query = e.target.value;
      paintRows();
    });

    panel.querySelectorAll('[data-tab]').forEach((b) =>
      b.addEventListener('click', () => {
        tab = b.dataset.tab;
        query = '';
        renderList();
      }),
    );
    panel.querySelector('[data-custom]').addEventListener('click', () => renderCustom());
  }

  function renderQuantity(food, existing = null) {
    setTitle(food.name, `每 100g：${Math.round(food.kcal)} kcal · ${macroLine(food)}`);
    const startGrams = existing ? existing.grams : food.serving ? food.grams : 100;
    panel.innerHTML = `<div class="sheet-pad">
      <div class="qty">
        <div class="qty__label">份量</div>
        <div class="qty__row">
          <button class="qty__step" data-step="-10">−</button>
          <div class="qty__inputwrap">
            <input class="qty__input" id="qty" type="number" min="1" max="5000" step="1" value="${startGrams}" inputmode="decimal">
            <span class="qty__unit">g</span>
          </div>
          <button class="qty__step" data-step="10">+</button>
        </div>
        <div class="chips chips--center">
          ${(() => {
            const unit = food.serving ? food.grams : 100;
            const presets = food.serving
              ? [
                  [0.5, '半份'],
                  [1, '1 份'],
                  [1.5, '1.5 份'],
                  [2, '2 份'],
                ].map(([k, l]) => [Math.round(unit * k), l])
              : [50, 100, 150, 200, 300].map((g) => [g, `${g}g`]);
            return presets
              .map(([g, l]) => `<button class="chip" data-g="${g}">${l}</button>`)
              .join('');
          })()}
        </div>
      </div>
      <div class="qty__preview" data-preview></div>
      <div class="sheet-actions">
        <button class="btn btn--primary btn--block" data-add>${existing ? '保存修改' : '添加'} · <span data-add-kcal></span> kcal</button>
        ${existing ? `<button class="btn btn--ghost btn--block btn--danger-text" data-del>删除这条记录</button>` : ''}
      </div>
    </div>`;

    const input = panel.querySelector('#qty');
    const preview = panel.querySelector('[data-preview]');
    const addKcal = panel.querySelector('[data-add-kcal]');

    const calc = () => {
      const g = clamp(num(input.value, 0), 0, 5000);
      const f = (x) => round((x * g) / 100, 1);
      return { grams: g, kcal: Math.round(f(food.kcal)), p: f(food.p), c: f(food.c), f: f(food.f) };
    };
    const paint = () => {
      const v = calc();
      preview.innerHTML = `
        <div class="qty__kcal"><b>${v.kcal}</b><span>kcal</span></div>
        <div class="qty__macros">
          ${[['蛋白', v.p, 'var(--p-color)'], ['碳水', v.c, 'var(--c-color)'], ['脂肪', v.f, 'var(--f-color)']]
            .map(([l, val, col]) => `<div><span>${l}</span><b style="color:${col}">${val}g</b></div>`)
            .join('')}
        </div>`;
      addKcal.textContent = v.kcal;
    };
    paint();
    input.addEventListener('input', paint);
    panel.querySelectorAll('[data-step]').forEach((b) =>
      b.addEventListener('click', () => {
        input.value = clamp(num(input.value) + Number(b.dataset.step), 1, 5000);
        paint();
      }),
    );
    panel.querySelectorAll('[data-g]').forEach((b) =>
      b.addEventListener('click', () => {
        input.value = b.dataset.g;
        paint();
      }),
    );
    panel.querySelector('[data-add]').addEventListener('click', () => {
      const v = calc();
      if (!v.grams) return;
      if (existing) {
        store.updateMealItem(existing.id, { ...v, grams: v.grams }, key);
        toast('已更新');
      } else {
        store.addMealItem(slot, { ...v, name: food.name, foodId: food.id }, key);
        store.markRecent(food.id);
        toast(`已记录 ${food.name} ${v.kcal} kcal`, { tone: 'success' });
      }
      closeSheet();
    });
    if (existing) {
      panel.querySelector('[data-del]').addEventListener('click', async () => {
        const ok = await confirmDialog({ title: '删除这条记录？', message: '删除后不可恢复。', okText: '删除', danger: true });
        if (!ok) return;
        store.removeMealItem(existing.id, key);
        toast('已删除');
        closeSheet();
      });
    }
  }

  function renderCustom() {
    setTitle('自定义食物', '营养值按每 100g 填写，会保存到你的食物库');
    panel.innerHTML = `<div class="sheet-pad">
      <div class="field"><label>食物名称</label><input id="cf-name" type="text" placeholder="例如 妈妈牌红烧肉" autocomplete="off"></div>
      <div class="field-row">
        <div class="field"><label>热量 kcal</label><input id="cf-kcal" type="number" inputmode="decimal" placeholder="0"></div>
        <div class="field"><label>蛋白质 g</label><input id="cf-p" type="number" inputmode="decimal" placeholder="0"></div>
      </div>
      <div class="field-row">
        <div class="field"><label>碳水 g</label><input id="cf-c" type="number" inputmode="decimal" placeholder="0"></div>
        <div class="field"><label>脂肪 g</label><input id="cf-f" type="number" inputmode="decimal" placeholder="0"></div>
      </div>
      <p class="hint">不确定热量时可以只填热量，宏量留空按 0 计算。</p>
      <div class="sheet-actions">
        <button class="btn btn--primary btn--block" data-save>保存到食物库并添加</button>
        <button class="btn btn--ghost btn--block" data-back>返回列表</button>
      </div>
    </div>`;

    panel.querySelector('[data-back]').addEventListener('click', renderList);
    panel.querySelector('[data-save]').addEventListener('click', () => {
      const name = panel.querySelector('#cf-name').value.trim();
      const kcal = num(panel.querySelector('#cf-kcal').value);
      if (!name) return toast('请填写食物名称', { tone: 'warn' });
      if (kcal <= 0) return toast('请填写热量', { tone: 'warn' });
      const food = {
        id: uid('f'),
        name,
        kcal,
        p: num(panel.querySelector('#cf-p').value),
        c: num(panel.querySelector('#cf-c').value),
        f: num(panel.querySelector('#cf-f').value),
        base: 100,
        serving: null,
        grams: 100,
        custom: true,
      };
      store.addFood(food);
      store.markRecent(food.id);
      renderQuantity(food);
    });
  }

  if (existingItem) renderQuantity(presetFood, existingItem);
  else if (presetFood) renderQuantity(presetFood);
  else if (store.state.favorites.length) renderList();
  else {
    tab = 'all';
    renderList();
  }
  return sheet;
}

export function openEditMealItem(slot, item, key = todayKey()) {
  const base = store.state.foods.find((f) => f.id === item.foodId);
  const factor = item.grams ? 100 / item.grams : 1;
  const food = base || {
    id: null,
    name: item.name,
    kcal: round(item.kcal * factor, 1),
    p: round(item.p * factor, 1),
    c: round(item.c * factor, 1),
    f: round(item.f * factor, 1),
    base: 100,
    serving: null,
    grams: 100,
  };
  return openAddFood(slot, { food, item, key });
}
