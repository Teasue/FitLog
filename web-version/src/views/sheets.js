import { store } from '../store.js';
import { openSheet, closeSheet, toast, icon, ring, confirmDialog } from '../ui.js';
import { esc, num, round, todayKey, relDay, durationText, fmt, download, uid } from '../util.js';
import { analyze, askAI, renderRich, autoGoals } from '../coach.js';
import { ACTIVITY_LEVELS, EXERCISE_LIBRARY } from '../data.js';
import { refresh } from '../nav.js';

export function openWeightSheet() {
  const s = store.state;
  const latest = store.latestWeight();
  const cur = s.profile.weight || latest?.value || '';
  const sheet = openSheet({
    title: '记录身体数据',
    subtitle: '建议每天起床后、空腹、同一条件下称重',
    size: 'compact',
    content: `<div class="sheet-pad">
      <div class="bigfield">
        <input id="w-val" type="number" inputmode="decimal" step="0.1" value="${cur}" placeholder="0.0">
        <span>kg</span>
      </div>
      <div class="field-row">
        <div class="field"><label>体脂率 %（可选）</label><input id="w-bf" type="number" inputmode="decimal" step="0.1" placeholder="—" value="${s.days[todayKey()]?.bodyFat || ''}"></div>
        <div class="field"><label>日期</label><input id="w-date" type="date" value="${todayKey()}"></div>
      </div>
      <div class="sheet-actions">
        <button class="btn btn--primary btn--block" data-save>保存</button>
        ${latest ? `<p class="hint">上次记录：${relDay(latest.key)} ${latest.value} kg</p>` : ''}
      </div>
    </div>`,
  });
  sheet.wrap.querySelector('[data-save]').addEventListener('click', () => {
    const w = num(sheet.wrap.querySelector('#w-val').value);
    const bf = num(sheet.wrap.querySelector('#w-bf').value);
    const key = sheet.wrap.querySelector('#w-date').value || todayKey();
    if (!(w > 0)) return toast('请输入体重', { tone: 'warn' });
    store.logBody({ key, weight: w, bodyFat: bf });
    closeSheet();
    toast('已记录体重', { tone: 'success' });
  });
}

const TONE = {
  good: { color: 'var(--good)', bg: 'var(--good-soft)', label: '做得好' },
  warn: { color: 'var(--warn)', bg: 'var(--warn-soft)', label: '要注意' },
  info: { color: 'var(--info)', bg: 'var(--info-soft)', label: '建议' },
};

export function openAnalysisSheet() {
  const a = analyze(store.state);
  const tone = a.score >= 80 ? 'var(--good)' : a.score >= 60 ? 'var(--accent)' : 'var(--warn)';
  const sheet = openSheet({
    title: 'AI 教练',
    subtitle: `基于近 7 天记录 · ${relDay(todayKey())}`,
    size: 'tall',
    content: `<div class="sheet-pad">
      <div class="scorecard">
        ${ring({ value: a.score, max: 100, size: 96, stroke: 9, color: tone, track: 'var(--ring-track)', center: `<b>${a.score}</b>`, sub: '状态分' })}
        <div class="scorecard__text">
          <h3>${esc(a.headline)}</h3>
          <p>${a.summary.loggedDays ? `近 7 天记录了 ${a.summary.loggedDays} 天饮食、${a.summary.trainingDays} 次训练，连续记录 ${a.summary.streak} 天。` : '记录越多，分析越准确。'}</p>
        </div>
      </div>
      <div class="section-title">本周洞察</div>
      ${
        a.insights.length
          ? a.insights
              .map(
                (i) => `<div class="insight" style="--tone:${(TONE[i.tone] || TONE.info).color};--tone-bg:${(TONE[i.tone] || TONE.info).bg}">
        <div class="insight__ic">${icon(i.icon, 18)}</div>
        <div><h4>${esc(i.title)}</h4><p>${esc(i.text)}</p></div>
      </div>`,
              )
              .join('')
          : '<p class="hint">还没有足够数据。</p>'
      }
      ${
        a.tips.length
          ? `<div class="section-title">下一步</div>
        <ol class="tips">${a.tips.map((t) => `<li>${esc(t)}</li>`).join('')}</ol>`
          : ''
      }
      <div class="section-title">大模型深度点评</div>
      <div class="ai-block" data-ai>
        <div class="ai-block__head">
          ${icon('sparkles', 18)}
          <div>
            <h4>让 AI 教练写一份详细建议</h4>
            <p>把上面的统计结果发送到你自己配置的模型接口，生成更具体的计划。</p>
          </div>
        </div>
        <div data-ai-out class="ai-out"></div>
        <button class="btn btn--primary btn--block" data-ai-run>${icon('sparkles', 16)} 生成 AI 分析</button>
      </div>
      <p class="hint" style="margin-top:10px">AI 建议仅供参考，不构成医疗建议。数据只会发送到你填写的接口地址。</p>
    </div>`,
  });

  const out = sheet.wrap.querySelector('[data-ai-out]');
  const btn = sheet.wrap.querySelector('[data-ai-run]');
  btn.addEventListener('click', async () => {
    if (!store.state.settings.ai.apiKey) {
      out.innerHTML = `<p class="hint">还没有配置接口地址和 API Key，请到「设置 → AI 教练」填写后重试。</p>`;
      return;
    }
    btn.disabled = true;
    btn.innerHTML = `<span class="spinner"></span> 正在分析…`;
    out.innerHTML = '';
    out.classList.remove('is-error');
    try {
      const text = await askAI(store.state, a);
      out.innerHTML = `<div class="ai-text">${renderRich(text)}</div>`;
    } catch (e) {
      out.classList.add('is-error');
      out.innerHTML = `<p class="hint">${esc(e.message || '请求失败')}</p>`;
    } finally {
      btn.disabled = false;
      btn.innerHTML = `${icon('refresh', 16)} 重新生成`;
    }
  });
}

export function openTemplateEditor(tplId = null) {
  const editing = tplId ? store.state.templates.find((t) => t.id === tplId) : null;
  const draft = editing
    ? { ...editing, exercises: editing.exercises.map((e) => ({ ...e })) }
    : { id: uid('t'), name: '', note: '', exercises: [{ name: '', sets: 4, reps: 8, weight: 0 }] };

  const sheet = openSheet({
    title: editing ? '编辑训练模板' : '新建训练模板',
    subtitle: '练之前先把动作排好，训练时只管执行',
    size: 'tall',
    content: '<div class="sheet-pad" data-form></div>',
  });
  const panel = sheet.wrap.querySelector('.sheet__body');

  function renderForm() {
    panel.innerHTML = `<div class="sheet-pad">
      <div class="field"><label>模板名称</label><input id="t-name" type="text" placeholder="例如 推 · 胸肩三头" value="${esc(draft.name)}" autocomplete="off"></div>
      <div class="section-title">动作 <span class="section-title__hint">组数 × 次数</span></div>
      <div class="exlist">
        ${draft.exercises
          .map(
            (e, i) => `<div class="exrow" data-i="${i}">
          <div class="exrow__name">
            <input class="exrow__title" data-k="name" type="text" list="ex-lib" placeholder="动作名称" value="${esc(e.name)}">
            <div class="exrow__nums">
              <label><input data-k="sets" type="number" inputmode="numeric" min="1" max="20" value="${e.sets}"><span>组</span></label>
              <span class="exrow__x">×</span>
              <label><input data-k="reps" type="number" inputmode="numeric" min="1" max="200" value="${e.reps}"><span>次</span></label>
              <span class="exrow__x">·</span>
              <label><input data-k="weight" type="number" inputmode="decimal" min="0" max="500" step="0.5" value="${e.weight || ''}" placeholder="0"><span>kg</span></label>
            </div>
          </div>
          <button class="iconbtn iconbtn--sm" data-del="${i}" aria-label="删除动作">${icon('trash', 16)}</button>
        </div>`,
          )
          .join('')}
      </div>
      <datalist id="ex-lib">${EXERCISE_LIBRARY.map((n) => `<option value="${esc(n)}">`).join('')}</datalist>
      <button class="btn btn--soft btn--block" data-add style="margin-top:12px">${icon('plus', 16)} 添加动作</button>
      <div class="sheet-actions">
        <button class="btn btn--primary btn--block" data-save>保存模板</button>
        ${editing ? `<button class="btn btn--ghost btn--block btn--danger-text" data-remove>删除模板</button>` : ''}
      </div>
    </div>`;

    panel.querySelectorAll('.exrow').forEach((row) => {
      const i = Number(row.dataset.i);
      row.querySelectorAll('[data-k]').forEach((inp) => {
        inp.addEventListener('change', () => {
          const k = inp.dataset.k;
          draft.exercises[i][k] = k === 'name' ? inp.value : num(inp.value);
        });
      });
    });
    panel.querySelectorAll('[data-del]').forEach((b) =>
      b.addEventListener('click', () => {
        draft.exercises.splice(Number(b.dataset.del), 1);
        if (!draft.exercises.length) draft.exercises.push({ name: '', sets: 4, reps: 8, weight: 0 });
        renderForm();
      }),
    );
    panel.querySelector('[data-add]').addEventListener('click', () => {
      draft.exercises.push({ name: '', sets: 4, reps: 8, weight: 0 });
      renderForm();
    });
    panel.querySelector('[data-save]').addEventListener('click', () => {
      const name = (panel.querySelector('#t-name').value || '').trim();
      if (!name) return toast('请填写模板名称', { tone: 'warn' });
      const exercises = draft.exercises
        .filter((e) => e.name.trim())
        .map((e) => ({ name: e.name.trim(), sets: Math.max(1, num(e.sets, 3)), reps: Math.max(1, num(e.reps, 8)), weight: num(e.weight) }));
      if (!exercises.length) return toast('至少添加一个动作', { tone: 'warn' });
      store.saveTemplate({ ...draft, name, exercises });
      closeSheet();
      toast(editing ? '模板已更新' : '模板已创建', { tone: 'success' });
      refresh();
    });
    if (editing) {
      panel.querySelector('[data-remove]').addEventListener('click', async () => {
        const ok = await confirmDialog({ title: '删除这个模板？', message: '历史训练记录不会受影响。', okText: '删除', danger: true });
        if (!ok) return;
        store.deleteTemplate(editing.id);
        closeSheet();
        toast('模板已删除');
        refresh();
      });
    }
  }
  renderForm();
}

export function openSessionSummary(workout) {
  const sets = workout.sets || [];
  const volume = sets.reduce((a, s) => a + num(s.weight) * num(s.reps), 0);
  const byEx = {};
  sets.forEach((s) => {
    byEx[s.exercise] = byEx[s.exercise] || { sets: 0, volume: 0, best: 0 };
    byEx[s.exercise].sets++;
    byEx[s.exercise].volume += s.weight * s.reps;
    byEx[s.exercise].best = Math.max(byEx[s.exercise].best, s.weight);
  });
  openSheet({
    title: '训练完成',
    subtitle: workout.name,
    size: 'compact',
    content: `<div class="sheet-pad">
      <div class="summary">
        <div><b>${durationText((workout.end - workout.start) / 1000)}</b><span>时长</span></div>
        <div><b>${sets.length}</b><span>完成组数</span></div>
        <div><b>${fmt(volume)}</b><span>总容量 kg</span></div>
      </div>
      <div class="section-title">动作明细</div>
      <div class="detaillist">
        ${Object.entries(byEx)
          .map(
            ([name, v]) => `<div class="detaillist__row">
          <span>${esc(name)}</span>
          <span class="muted">${v.sets} 组 · 最大 ${v.best}kg</span>
          <b>${fmt(v.volume)}</b>
        </div>`,
          )
          .join('')}
      </div>
      <button class="btn btn--primary btn--block" data-sheet-close style="margin-top:16px">好</button>
    </div>`,
  });
}

/* ---------------- 设置 ---------------- */

export function openSettingsSheet() {
  const s = store.state;
  const sheet = openSheet({
    title: '设置',
    subtitle: '目标、AI 与数据管理',
    size: 'full',
    content: `<div class="sheet-pad" data-settings></div>`,
  });
  const panel = sheet.wrap.querySelector('.sheet__body');

  const seg = (name, value, opts) => `<div class="seg" data-seg="${name}">
    ${opts.map((o) => `<button class="seg__item ${value === o.id ? 'is-on' : ''}" data-val="${o.id}">${esc(o.label)}</button>`).join('')}
  </div>`;

  function render() {
    const st = store.state;
    const g = st.goals;
    const p = st.profile;
    const calc = autoGoals(p);
    panel.innerHTML = `<div class="sheet-pad">
      <div class="section-title">身体资料</div>
      <div class="field-group">
        <div class="field"><label>昵称</label><input data-p="name" type="text" value="${esc(p.name)}" placeholder="怎么称呼你"></div>
        <div class="field"><label>性别</label>${seg('sex', p.sex, [{ id: 'male', label: '男' }, { id: 'female', label: '女' }])}</div>
        <div class="field-row">
          <div class="field"><label>年龄</label><input data-p="age" type="number" inputmode="numeric" value="${p.age}"></div>
          <div class="field"><label>身高 cm</label><input data-p="height" type="number" inputmode="decimal" value="${p.height}"></div>
        </div>
        <div class="field-row">
          <div class="field"><label>当前体重 kg</label><input data-p="weight" type="number" inputmode="decimal" step="0.1" value="${p.weight}"></div>
          <div class="field"><label>目标体重 kg</label><input data-p="targetWeight" type="number" inputmode="decimal" step="0.1" value="${p.targetWeight}"></div>
        </div>
        <div class="field"><label>日常活动量</label>
          <select data-p="activity">
            ${ACTIVITY_LEVELS.map((a) => `<option value="${a.id}" ${p.activity === a.id ? 'selected' : ''}>${a.label} · ${a.note}</option>`).join('')}
          </select>
        </div>
      </div>
      <p class="hint">基础代谢约 ${calc.bmr} kcal，日常消耗约 ${calc.tdee} kcal。</p>

      <div class="section-title">每日目标</div>
      <div class="field-group">
        <div class="field-row">
          <div class="field"><label>热量 kcal</label><input data-g="kcal" type="number" inputmode="numeric" value="${g.kcal}"></div>
          <div class="field"><label>蛋白质 g</label><input data-g="protein" type="number" inputmode="numeric" value="${g.protein}"></div>
        </div>
        <div class="field-row">
          <div class="field"><label>碳水 g</label><input data-g="carbs" type="number" inputmode="numeric" value="${g.carbs}"></div>
          <div class="field"><label>脂肪 g</label><input data-g="fat" type="number" inputmode="numeric" value="${g.fat}"></div>
        </div>
        <div class="field-row">
          <div class="field"><label>饮水 ml</label><input data-g="water" type="number" inputmode="numeric" step="100" value="${g.water}"></div>
          <div class="field"><label>每周训练 次</label><input data-g="workoutsPerWeek" type="number" inputmode="numeric" value="${g.workoutsPerWeek}"></div>
        </div>
      </div>
      <button class="btn btn--soft btn--block" data-auto>${icon('sparkles', 16)} 按身体数据自动计算（轻减脂 · -15%）</button>

      <div class="section-title">训练偏好</div>
      <div class="field"><label>默认组间休息</label>${seg('rest', String(st.settings.restSeconds), [{ id: '60', label: '60 秒' }, { id: '90', label: '90 秒' }, { id: '120', label: '120 秒' }])}</div>

      <div class="section-title">AI 教练</div>
      <p class="hint" style="margin-bottom:10px">接入任意兼容 OpenAI 的接口（DeepSeek、OpenAI、通义、本地 Ollama 等）。Key 只保存在本机浏览器。</p>
      <div class="field-group">
        <div class="field"><label>接口地址</label><input data-a="baseUrl" type="url" value="${esc(st.settings.ai.baseUrl)}" placeholder="https://api.openai.com/v1" autocapitalize="off" autocomplete="off"></div>
        <div class="field"><label>模型名称</label><input data-a="model" type="text" value="${esc(st.settings.ai.model)}" placeholder="gpt-4o-mini / deepseek-chat" autocapitalize="off" autocomplete="off"></div>
        <div class="field"><label>API Key</label><input data-a="apiKey" type="password" value="${esc(st.settings.ai.apiKey)}" placeholder="sk-..." autocomplete="off"></div>
      </div>

      <div class="section-title">外观</div>
      ${seg('theme', st.settings.theme, [{ id: 'auto', label: '跟随系统' }, { id: 'light', label: '浅色' }, { id: 'dark', label: '深色' }])}

      <div class="section-title">数据</div>
      <div class="btnrow">
        <button class="btn btn--soft" data-export>${icon('download', 16)} 导出备份</button>
        <button class="btn btn--soft" data-import>${icon('upload', 16)} 导入备份</button>
      </div>
      <button class="btn btn--ghost btn--block btn--danger-text" data-reset style="margin-top:10px">清空全部数据</button>
      <input type="file" accept="application/json,.json" data-file hidden>

      <p class="hint" style="margin-top:18px;text-align:center">FitLog · 存放在本机，不上传任何服务器<br>在 Safari 中「分享 → 添加到主屏幕」获得最佳体验</p>
    </div>`;

    const bind = (sel, handler) => panel.querySelectorAll(sel).forEach((el) => el.addEventListener('change', handler));

    bind('[data-p]', (e) => {
      const k = e.target.dataset.p;
      const v = ['age', 'height', 'weight', 'targetWeight'].includes(k) ? num(e.target.value) : e.target.value;
      store.updateProfile({ [k]: v });
    });
    bind('[data-g]', (e) => store.updateGoals({ [e.target.dataset.g]: num(e.target.value) }));
    bind('[data-a]', (e) => {
      const k = e.target.dataset.a;
      store.updateSettings({ ai: { ...store.state.settings.ai, [k]: e.target.value.trim() } });
    });

    panel.querySelectorAll('[data-seg]').forEach((group) => {
      group.addEventListener('click', (e) => {
        const btn = e.target.closest('[data-val]');
        if (!btn) return;
        const name = group.dataset.seg;
        const val = btn.dataset.val;
        if (name === 'sex') store.updateProfile({ sex: val });
        if (name === 'rest') store.updateSettings({ restSeconds: Number(val) });
        if (name === 'theme') {
          store.updateSettings({ theme: val });
          applyTheme(val);
        }
        render();
      });
    });

    panel.querySelector('[data-auto]').addEventListener('click', () => {
      const r = autoGoals(store.state.profile);
      store.updateGoals({ kcal: r.kcal, protein: r.protein, carbs: r.carbs, fat: r.fat, water: Math.round(r.water / 50) * 50 });
      toast(`已按 ${r.kcal} kcal 设置目标`, { tone: 'success' });
      render();
    });

    panel.querySelector('[data-export]').addEventListener('click', () => {
      const d = new Date();
      download(`fitlog-${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, '0')}${String(d.getDate()).padStart(2, '0')}.json`, store.exportJSON());
      toast('已导出备份文件');
    });

    const file = panel.querySelector('[data-file]');
    panel.querySelector('[data-import]').addEventListener('click', () => file.click());
    file.addEventListener('change', async () => {
      const f = file.files?.[0];
      if (!f) return;
      try {
        const text = await f.text();
        const ok = await confirmDialog({
          title: '导入备份？',
          message: '导入会覆盖当前全部数据，建议先导出一份备份。',
          okText: '覆盖导入',
          danger: true,
        });
        if (!ok) return;
        store.importJSON(JSON.parse(text));
        toast('导入成功', { tone: 'success' });
        closeSheet();
      } catch (err) {
        toast(err.message || '导入失败', { tone: 'danger' });
      } finally {
        file.value = '';
      }
    });

    panel.querySelector('[data-reset]').addEventListener('click', async () => {
      const ok = await confirmDialog({ title: '清空全部数据？', message: '所有饮食、训练、体重记录都会被删除，且无法恢复。', okText: '清空', danger: true });
      if (!ok) return;
      store.reset();
      closeSheet();
      toast('已清空');
    });
  }
  render();
}

export function applyTheme(theme) {
  const root = document.documentElement;
  const dark = theme === 'dark' || (theme === 'auto' && window.matchMedia('(prefers-color-scheme: dark)').matches);
  root.dataset.theme = dark ? 'dark' : 'light';
  root.style.colorScheme = dark ? 'dark' : 'light';
  document.querySelectorAll('meta[name="theme-color"]').forEach((m) => {
    m.setAttribute('content', dark ? '#0B0B0F' : '#F5F5F7');
  });
}
