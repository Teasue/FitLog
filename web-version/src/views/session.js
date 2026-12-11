import { store } from '../store.js';
import { icon, toast, openSheet, closeSheet, confirmDialog } from '../ui.js';
import { go, refresh } from '../nav.js';
import { esc, num, fmt, mmss, durationText, uid } from '../util.js';
import { openSessionSummary } from './sheets.js';
import { EXERCISE_LIBRARY } from '../data.js';

let restEnd = 0;
let restTotal = 0;
let restNotified = false;
let tickId = null;

function restBar() {
  const left = restEnd - Date.now();
  if (left <= 0) return '';
  const p = Math.max(0, Math.min(1, left / restTotal));
  return `<div class="restbar" data-rest>
    <div class="restbar__progress" style="width:${p * 100}%"></div>
    <div class="restbar__label">${icon('timer', 16)} 休息 <b data-rest-time>${mmss(left)}</b></div>
    <div class="restbar__actions">
      <button data-rest-add>+15s</button>
      <button data-rest-skip>跳过</button>
    </div>
  </div>`;
}

export function renderSession(state) {
  const ses = store.session();
  if (!ses) {
    go('train');
    return '<div class="view"><p class="hint">没有进行中的训练</p></div>';
  }
  const doneSets = ses.exercises.reduce((a, e) => a + e.sets.filter((s) => s.done).length, 0);
  const totalSets = ses.exercises.reduce((a, e) => a + e.sets.length, 0);
  const volume = ses.exercises.reduce((a, e) => a + e.sets.filter((s) => s.done).reduce((x, s) => x + num(s.weight) * num(s.reps), 0), 0);

  return `<div class="view view--session">
    <header class="sessionhead">
      <button class="iconbtn" data-back aria-label="返回">${icon('back', 20)}</button>
      <div class="sessionhead__mid">
        <div class="sessionhead__name">${esc(ses.name)}</div>
        <div class="sessionhead__time"><span data-elapsed>00:00</span> · ${fmt(volume)} kg</div>
      </div>
      <button class="btn btn--primary btn--sm" data-finish>完成</button>
    </header>
    <div class="sessionprogress"><div style="width:${totalSets ? (doneSets / totalSets) * 100 : 0}%"></div></div>

    <div class="sessionbody">
      ${ses.exercises
        .map(
          (ex, i) => `<section class="excard" data-ex="${ex.id}">
        <div class="excard__head">
          <div>
            <h3>${esc(ex.name)}</h3>
            <p>目标 ${ex.targetSets} 组 × ${ex.targetReps} 次</p>
          </div>
          <span class="excard__count">${ex.sets.filter((s) => s.done).length}/${ex.sets.length}</span>
        </div>
        <div class="settable">
          <div class="settable__head"><span>组</span><span>重量 kg</span><span>次数</span><span></span></div>
          ${ex.sets
            .map(
              (s, si) => `<div class="setrow ${s.done ? 'is-done' : ''}" data-ex="${i}" data-set="${si}">
            <span class="setrow__idx">${si + 1}</span>
            <label class="setrow__field"><input data-w type="number" inputmode="decimal" step="0.5" min="0" value="${s.weight || ''}" placeholder="0"><span>kg</span></label>
            <label class="setrow__field"><input data-r type="number" inputmode="numeric" min="0" value="${s.reps || ''}" placeholder="0"><span>次</span></label>
            <button class="setcheck" data-toggle aria-label="完成这组">${icon('check', 17)}</button>
          </div>`,
            )
            .join('')}
        </div>
        <div class="excard__actions">
          <button class="btn btn--ghost btn--sm" data-addset>${icon('plus', 14)} 加一组</button>
          <button class="btn btn--ghost btn--sm" data-delmontage>${icon('trash', 14)} 删一组</button>
        </div>
      </section>`,
        )
        .join('')}
      <button class="btn btn--soft btn--block" data-addex>${icon('plus', 16)} 添加动作</button>
      <button class="btn btn--ghost btn--block btn--danger-text" data-abandon>放弃本次训练</button>
      <p class="hint" style="text-align:center;margin-top:12px">训练开始于 ${new Date(ses.start).getHours()}:${String(new Date(ses.start).getMinutes()).padStart(2, '0')}</p>
    </div>
    ${restBar()}
  </div>`;
}

export function bindSession(root) {
  const ses = store.session();
  if (!ses) return;

  const elapsedEl = root.querySelector('[data-elapsed]');
  const start = ses.start;
  const paintElapsed = () => {
    if (!elapsedEl) return;
    elapsedEl.textContent = mmss(Date.now() - start);
  };
  paintElapsed();

  const clearTick = () => {
    clearInterval(tickId);
    tickId = null;
  };
  clearTick();
  tickId = setInterval(() => {
    if (!document.body.contains(elapsedEl)) return clearTick();
    paintElapsed();
    if (restEnd > Date.now()) {
      const t = root.querySelector('[data-rest-time]');
      if (t) t.textContent = mmss(restEnd - Date.now());
      const bar = root.querySelector('[data-rest] .restbar__progress');
      if (bar) bar.style.width = `${Math.max(0, Math.min(1, (restEnd - Date.now()) / restTotal)) * 100}%`;
      restNotified = false;
    } else if (restEnd && !restNotified) {
      restNotified = true;
      restEnd = 0;
      root.querySelector('[data-rest]')?.remove();
      toast('休息结束，继续下一组', { tone: 'success' });
    }
  }, 500);

  const startRest = (sec) => {
    restTotal = sec * 1000;
    restEnd = Date.now() + restTotal;
    restNotified = false;
  };

  root.querySelector('[data-back]')?.addEventListener('click', () => go('train'));

  root.querySelectorAll('.excard').forEach((card, ei) => {
    const ex = ses.exercises[ei];
    card.querySelectorAll('.setrow').forEach((row, si) => {
      const s = ex.sets[si];
      const wIn = row.querySelector('[data-w]');
      const rIn = row.querySelector('[data-r]');
      const save = () => {
        store.updateSession((session) => {
          const target = session.exercises[ei].sets[si];
          target.weight = num(wIn.value);
          target.reps = num(rIn.value);
        });
      };
      wIn.addEventListener('change', save);
      rIn.addEventListener('change', save);
      row.querySelector('[data-toggle]').addEventListener('click', () => {
        const turnedOn = !s.done;
        if (turnedOn) startRest(store.state.settings.restSeconds || 90);
        store.updateSession((session) => {
          const target = session.exercises[ei].sets[si];
          target.weight = num(wIn.value);
          target.reps = num(rIn.value);
          target.done = turnedOn;
        });
        if (turnedOn) {
          toast(`${num(wIn.value)} kg × ${num(rIn.value)} 次 完成`, { tone: 'success', duration: 1400 });
        }
      });
    });

    card.querySelector('[data-addset]')?.addEventListener('click', () => {
      store.updateSession((session) => {
        const target = session.exercises[ei];
        const last = target.sets[target.sets.length - 1];
        target.sets.push({ id: uid('set'), weight: last ? num(last.weight) : 0, reps: last ? num(last.reps) : target.targetReps, done: false });
      });
    });
    card.querySelector('[data-delmontage]')?.addEventListener('click', () => {
      store.updateSession((session) => {
        const target = session.exercises[ei];
        if (target.sets.length > 1) target.sets.pop();
      });
    });
  });

  bindRest(root);

  root.querySelector('[data-addex]')?.addEventListener('click', () => {
    const sheet = openSheet({
      title: '添加动作',
      size: 'compact',
      content: `<div class="sheet-pad">
        <div class="field"><label>动作名称</label><input id="ax-name" type="text" list="ax-lib" placeholder="例如 哑铃卧推" autocomplete="off"></div>
        <datalist id="ax-lib">${EXERCISE_LIBRARY.map((n) => `<option value="${esc(n)}">`).join('')}</datalist>
        <div class="field-row">
          <div class="field"><label>组数</label><input id="ax-sets" type="number" inputmode="numeric" value="3"></div>
          <div class="field"><label>次数</label><input id="ax-reps" type="number" inputmode="numeric" value="10"></div>
        </div>
        <button class="btn btn--primary btn--block" data-ok>添加</button>
      </div>`,
    });
    sheet.wrap.querySelector('[data-ok]').addEventListener('click', () => {
      const name = sheet.wrap.querySelector('#ax-name').value.trim();
      if (!name) return toast('请输入动作名称', { tone: 'warn' });
      const sets = Math.max(1, num(sheet.wrap.querySelector('#ax-sets').value, 3));
      const reps = Math.max(1, num(sheet.wrap.querySelector('#ax-reps').value, 10));
      store.updateSession((session) => {
        session.exercises.push({
          id: uid('e'),
          name,
          targetSets: sets,
          targetReps: reps,
          sets: Array.from({ length: sets }, () => ({ id: uid('set'), weight: 0, reps, done: false })),
        });
      });
      closeSheet();
    });
  });

  root.querySelector('[data-finish]')?.addEventListener('click', async () => {
    const s = store.session();
    const done = s.exercises.reduce((a, e) => a + e.sets.filter((x) => x.done).length, 0);
    if (!done) {
      const ok = await confirmDialog({ title: '还没有完成任何一组', message: '确定要结束这次训练吗？', okText: '结束', danger: true });
      if (!ok) return;
    }
    const w = store.finishSession();
    restEnd = 0;
    clearTick();
    if (w) openSessionSummary(w);
    refresh();
  });

  root.querySelector('[data-abandon]')?.addEventListener('click', async () => {
    const ok = await confirmDialog({ title: '放弃本次训练？', message: '这次的数据不会被保存。', okText: '放弃', danger: true });
    if (!ok) return;
    store.cancelSession();
    restEnd = 0;
    clearTick();
    go('train');
  });

  return () => clearTick();
}

function bindRest(root) {
  root.querySelector('[data-rest-add]')?.addEventListener('click', () => {
    restEnd += 15000;
    restTotal += 15000;
    toast('+15 秒');
  });
  root.querySelector('[data-rest-skip]')?.addEventListener('click', () => {
    restEnd = 0;
    root.querySelector('[data-rest]')?.remove();
  });
}

export function cleanupSession() {
  clearInterval(tickId);
  tickId = null;
}
