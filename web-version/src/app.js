import { store } from './store.js';
import { bindNav } from './nav.js';
import { icon } from './ui.js';
import { applyTheme, openSettingsSheet } from './views/sheets.js';
import { renderToday, bindToday } from './views/today.js';
import { renderTrain, bindTrain } from './views/train.js';
import { renderDiet, bindDiet, resetDietDay } from './views/diet.js';
import { renderBody, bindBody } from './views/body.js';
import { renderStats, bindStats } from './views/stats.js';
import { renderSession, bindSession } from './views/session.js';
import { weekdayCN, todayKey, parseKey } from './util.js';

const ROUTES = {
  today: { title: '今日', kicker: () => dateLine(), html: renderToday, bind: bindToday, tab: true },
  train: { title: '训练', kicker: () => '模板 · 记录 · 容量', html: renderTrain, bind: bindTrain, tab: true },
  diet: { title: '饮食', kicker: () => '每一餐的热量与营养', html: renderDiet, bind: bindDiet, tab: true },
  body: { title: '身体', kicker: () => '体重 · 体脂 · 饮水', html: renderBody, bind: bindBody, tab: true },
  stats: { title: '统计', kicker: () => '趋势与达标情况', html: renderStats, bind: bindStats, tab: true },
  session: { title: '训练中', kicker: () => '', html: renderSession, bind: bindSession, tab: false },
};

const TABS = [
  { id: 'today', label: '今日', icon: 'home' },
  { id: 'train', label: '训练', icon: 'dumbbell' },
  { id: 'diet', label: '饮食', icon: 'bowl' },
  { id: 'body', label: '身体', icon: 'body' },
  { id: 'stats', label: '统计', icon: 'chart' },
];

const app = document.getElementById('app');
let lastRoute = 'today';
let cleanup = null;

function dateLine() {
  const d = parseKey(todayKey());
  return `${d.getMonth() + 1}月${d.getDate()}日 · ${weekdayCN(todayKey())}`;
}

function currentRoute() {
  const h = (location.hash || '').replace(/^#\/?/, '').split('?')[0];
  return ROUTES[h] ? h : 'today';
}

function go(route) {
  if (currentRoute() === route) {
    render();
    return;
  }
  location.hash = '#/' + route;
}

function topbar(route, view) {
  return `<header class="topbar">
    <div class="topbar__row">
      <div>
        <div class="topbar__kicker">${view.kicker()}</div>
        <h1 class="topbar__title">${view.title}</h1>
      </div>
      <div class="topbar__actions">
        ${
          route === 'today'
            ? `<button class="iconbtn iconbtn--glass" data-top-settings aria-label="设置">${icon('gear', 20)}</button>`
            : `<button class="iconbtn iconbtn--glass" data-top-settings aria-label="设置">${icon('gear', 20)}</button>`
        }
      </div>
    </div>
  </header>`;
}

function tabbar(route) {
  return `<nav class="tabbar">
    ${TABS.map(
      (t) => `<button class="tab ${route === t.id ? 'is-on' : ''}" data-tab="${t.id}">
      <span class="tab__ic">${icon(t.icon, 23)}</span>
      <span class="tab__label">${t.label}</span>
    </button>`,
    ).join('')}
  </nav>`;
}

function render() {
  const route = currentRoute();
  const view = ROUTES[route];
  const mainEl = app.querySelector('#main');
  const keepScroll = route === lastRoute && mainEl ? mainEl.scrollTop : 0;

  if (route === 'diet' && lastRoute !== 'diet') resetDietDay();

  try {
    cleanup?.();
  } catch {
    /* noop */
  }
  cleanup = null;

  app.innerHTML = `<div class="app ${view.tab ? '' : 'app--plain'}">
    <main class="content" id="main">
      ${view.tab ? topbar(route, view) : ''}
      ${view.html(store.state)}
    </main>
    ${view.tab ? tabbar(route) : ''}
  </div>`;

  const main = app.querySelector('#main');
  if (keepScroll) main.scrollTop = keepScroll;
  const c = view.bind?.(main, store.state);
  if (typeof c === 'function') cleanup = c;

  lastRoute = route;
}

document.addEventListener('click', (e) => {
  const tab = e.target.closest('[data-tab]');
  if (tab) return go(tab.dataset.tab);
  if (e.target.closest('[data-top-settings]')) openSettingsSheet();
});

app.addEventListener('refresh', () => render());
window.addEventListener('hashchange', render);

document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'visible') render();
});

// iOS 键盘弹出时把输入框滚到可视区域中间，避免被键盘挡住
document.addEventListener('focusin', (e) => {
  const t = e.target;
  if (t && t.tagName === 'INPUT' && t.type !== 'checkbox') {
    setTimeout(() => {
      try {
        t.scrollIntoView({ block: 'center', behavior: 'smooth' });
      } catch {
        /* noop */
      }
    }, 320);
  }
});

applyTheme(store.state.settings.theme);
store.persist();
window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
  if (store.state.settings.theme === 'auto') applyTheme('auto');
});

bindNav({ navigate: go, refresh: render });
store.subscribe(() => render());

render();

if ('serviceWorker' in navigator && location.protocol !== 'file:') {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register('./sw.js').catch(() => {});
  });
}

window.__fitlog = { store, render };
