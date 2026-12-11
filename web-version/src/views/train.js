import { store } from '../store.js';
import { icon, toast, emptyState, confirmDialog } from '../ui.js';
import { go } from '../nav.js';
import { esc, fmt, durationText, timeHM, shortDate, weekdayCN } from '../util.js';
import { openTemplateEditor, openSessionSummary } from './sheets.js';

export function renderTrain(state) {
  const ses = store.session();
  const templates = state.templates;
  const history = Object.keys(state.days)
    .sort()
    .reverse()
    .flatMap((k) => (state.days[k].workouts || []).map((w) => ({ ...w, key: k })))
    .slice(0, 12);

  return `<div class="view">
    ${
      ses
        ? `<section class="sessioncard">
        <div class="sessioncard__top">
          <span class="chip chip--live"><span class="dot"></span>进行中</span>
          <span class="sessioncard__time">${timeHM(ses.start)} 开始</span>
        </div>
        <h3>${esc(ses.name)}</h3>
        <p>${ses.exercises.length} 个动作 · ${ses.exercises.reduce((a, e) => a + e.sets.filter((x) => x.done).length, 0)}/${ses.exercises.reduce((a, e) => a + e.sets.length, 0)} 组已完成</p>
        <div class="sessioncard__actions">
          <button class="btn btn--primary" data-resume>继续训练</button>
          <button class="btn btn--ghost" data-discard>放弃</button>
        </div>
      </section>`
        : ''
    }

    <div class="section-head">
      <h2>训练模板</h2>
      <button class="linkbtn" data-newtpl>${icon('plus', 14)} 新建</button>
    </div>
    <div class="tplgrid">
      ${templates
        .map(
          (t) => `<div class="tpl">
        <div class="tpl__top">
          <h4>${esc(t.name)}</h4>
          <button class="iconbtn iconbtn--sm" data-edittpl="${t.id}" aria-label="编辑">${icon('edit', 15)}</button>
        </div>
        <p class="tpl__note">${esc(t.note || t.exercises.map((e) => e.name).slice(0, 2).join(' · '))}</p>
        <div class="tpl__meta">${t.exercises.length} 个动作 · 约 ${Math.max(15, t.exercises.reduce((a, e) => a + e.sets, 0) * 3)} 分钟</div>
        <button class="tpl__start" data-starttpl="${t.id}">${icon('play', 14)} 开始</button>
      </div>`,
        )
        .join('')}
    </div>

    <button class="freetrain" data-freetrain>
      <span class="freetrain__ic">${icon('bolt', 18)}</span>
      <span class="freetrain__body">
        <b>自由训练</b>
        <i>不套模板，边练边加动作</i>
      </span>
      ${icon('chevron', 15)}
    </button>

    <div class="section-head">
      <h2>训练记录</h2>
      ${history.length ? `<span class="section-head__count">${history.length} 条</span>` : ''}
    </div>
    ${
      history.length
        ? `<div class="histlist">${history
            .map(
              (w) => `<button class="histrow" data-hist="${w.id}" data-key="${w.key}">
          <div class="histrow__date"><b>${shortDate(w.key)}</b><span>${weekdayCN(w.key)}</span></div>
          <div class="histrow__body">
            <div class="histrow__name">${esc(w.name)}</div>
            <div class="histrow__meta">${durationText((w.end - w.start) / 1000)} · ${(w.sets || []).length} 组 · ${fmt(store.volume(w))} kg</div>
          </div>
          ${icon('chevron', 15)}
        </button>`,
            )
            .join('')}</div>`
        : emptyState({
            iconName: 'dumbbell',
            title: '还没有训练记录',
            text: '选一个模板开始今天的训练，每个动作的组数、重量、次数都会被记录下来。',
          })
    }
  </div>`;
}

export function bindTrain(root, state) {
  root.querySelector('[data-resume]')?.addEventListener('click', () => go('session'));
  root.querySelector('[data-discard]')?.addEventListener('click', async () => {
    const ok = await confirmDialog({ title: '放弃这次训练？', message: '已记录的数据不会保存。', okText: '放弃', danger: true });
    if (!ok) return;
    store.cancelSession();
    toast('已放弃');
  });
  root.querySelectorAll('[data-starttpl]').forEach((b) =>
    b.addEventListener('click', () => {
      const tpl = state.templates.find((t) => t.id === b.dataset.starttpl);
      if (!tpl) return;
      if (store.session()) return toast('还有一次训练没结束', { tone: 'warn' });
      store.startSession(tpl);
      go('session');
    }),
  );
  root.querySelectorAll('[data-edittpl]').forEach((b) => b.addEventListener('click', () => openTemplateEditor(b.dataset.edittpl)));
  root.querySelector('[data-newtpl]')?.addEventListener('click', () => openTemplateEditor());
  root.querySelector('[data-freetrain]')?.addEventListener('click', () => {
    if (store.session()) return toast('还有一次训练没结束', { tone: 'warn' });
    store.startSession({ name: '自由训练', exercises: [] });
    go('session');
  });
  root.querySelectorAll('[data-hist]').forEach((b) =>
    b.addEventListener('click', () => {
      const w = state.days[b.dataset.key]?.workouts.find((x) => x.id === b.dataset.hist);
      if (w) openSessionSummary(w);
    }),
  );
}
