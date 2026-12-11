import { todayKey, uid, num, round, sum } from './util.js';
import { SEED_FOODS, SEED_TEMPLATES, DEFAULT_PROFILE, DEFAULT_GOALS, MEAL_SLOTS } from './data.js';

const KEY = 'fitlog.v2';

function freshState() {
  return {
    version: 2,
    createdAt: Date.now(),
    profile: { ...DEFAULT_PROFILE },
    goals: { ...DEFAULT_GOALS },
    foods: SEED_FOODS.map((f) => ({ ...f })),
    favorites: [],
    recent: [],
    templates: SEED_TEMPLATES.map((t) => ({ ...t, exercises: t.exercises.map((e) => ({ ...e })) })),
    days: {},
    session: null,
    settings: {
      theme: 'auto',
      ai: { enabled: false, baseUrl: 'https://api.openai.com/v1', model: '', apiKey: '' },
      restSeconds: 90,
      seeded: true,
    },
  };
}

function normalize(s) {
  const base = freshState();
  const out = { ...base, ...s };
  out.profile = { ...base.profile, ...(s.profile || {}) };
  out.goals = { ...base.goals, ...(s.goals || {}) };
  out.settings = { ...base.settings, ...(s.settings || {}), ai: { ...base.settings.ai, ...((s.settings || {}).ai || {}) } };
  out.foods = Array.isArray(s.foods) && s.foods.length ? s.foods : base.foods;
  out.templates = Array.isArray(s.templates) && s.templates.length ? s.templates : base.templates;
  out.favorites = Array.isArray(s.favorites) ? s.favorites : [];
  out.recent = Array.isArray(s.recent) ? s.recent : [];
  out.days = s.days && typeof s.days === 'object' ? s.days : {};
  for (const [k, d] of Object.entries(out.days)) {
    out.days[k] = { meals: [], workouts: [], water: 0, weight: null, bodyFat: null, note: '', ...d };
  }
  return out;
}

function load() {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) return normalize(JSON.parse(raw));
  } catch (e) {
    console.warn('读取本地数据失败', e);
  }
  return freshState();
}

export const store = {
  state: load(),
  listeners: new Set(),
  saveTimer: null,

  subscribe(fn) {
    this.listeners.add(fn);
    return () => this.listeners.delete(fn);
  },

  emit(reason = 'update') {
    this.listeners.forEach((fn) => fn(this.state, reason));
  },

  persist() {
    clearTimeout(this.saveTimer);
    try {
      localStorage.setItem(KEY, JSON.stringify(this.state));
    } catch (e) {
      console.warn('保存失败', e);
    }
  },

  commit(mutator, reason = 'update') {
    mutator?.(this.state);
    this.persist();
    this.emit(reason);
  },

  replace(next, reason = 'replace') {
    this.state = normalize(next);
    this.persist();
    this.emit(reason);
  },

  reset() {
    this.state = freshState();
    this.persist();
    this.emit('reset');
  },

  /* ---------- 日期与当日数据 ---------- */

  ensureDay(key = todayKey()) {
    const s = this.state;
    if (!s.days[key]) {
      s.days[key] = { meals: [], workouts: [], water: 0, weight: null, bodyFat: null, note: '' };
    }
    const d = s.days[key];
    d.meals = d.meals || [];
    d.workouts = d.workouts || [];
    d.water = num(d.water);
    return d;
  },

  day(key = todayKey()) {
    return this.state.days[key] || { meals: [], workouts: [], water: 0, weight: null, bodyFat: null, note: '' };
  },

  meals(key = todayKey()) {
    return this.day(key).meals || [];
  },

  workouts(key = todayKey()) {
    return this.day(key).workouts || [];
  },

  nutrition(key = todayKey()) {
    const meals = this.meals(key);
    const t = { kcal: 0, p: 0, c: 0, f: 0 };
    for (const m of meals) {
      t.kcal += num(m.kcal);
      t.p += num(m.p);
      t.c += num(m.c);
      t.f += num(m.f);
    }
    return t;
  },

  volume(workout) {
    return sum(workout?.sets || [], (s) => (s.done ? num(s.weight) * num(s.reps) : 0));
  },

  dayWorkoutStats(key = todayKey()) {
    const ws = this.workouts(key);
    const volume = sum(ws, (w) => this.volume(w));
    const sets = sum(ws, (w) => (w.sets || []).filter((s) => s.done).length);
    const minutes = sum(ws, (w) => (w.end && w.start ? (w.end - w.start) / 60000 : 0));
    return { count: ws.length, volume, sets, minutes };
  },

  weightSeries(days = 30, endKey = todayKey()) {
    const out = [];
    for (let i = days - 1; i >= 0; i--) {
      const k = addDaysLocal(endKey, -i);
      const w = this.state.days[k]?.weight;
      if (num(w) > 0) out.push({ key: k, value: num(w), bodyFat: num(this.state.days[k]?.bodyFat) || null });
    }
    return out;
  },

  latestWeight() {
    const keys = Object.keys(this.state.days)
      .filter((k) => num(this.state.days[k]?.weight) > 0)
      .sort();
    if (!keys.length) return null;
    const k = keys[keys.length - 1];
    return { key: k, value: num(this.state.days[k].weight), bodyFat: num(this.state.days[k].bodyFat) || null };
  },

  lastNDays(n, endKey = todayKey()) {
    return Array.from({ length: n }, (_, i) => addDaysLocal(endKey, -(n - 1 - i)));
  },

  calorieSeries(n) {
    return this.lastNDays(n).map((k) => ({ key: k, value: this.nutrition(k).kcal }));
  },

  streak() {
    let n = 0;
    let k = todayKey();
    if (!hasRecord(this.state.days[k])) k = addDaysLocal(k, -1);
    while (hasRecord(this.state.days[k])) {
      n++;
      k = addDaysLocal(k, -1);
    }
    return n;
  },

  /* ---------- 饮食 ---------- */

  addMealItem(slot, item, key = todayKey()) {
    return this.commit((s) => {
      const d = this.ensureDay(key);
      d.meals.push({ id: uid('m'), slot, time: Date.now(), ...item });
    }, 'diet');
  },

  removeMealItem(id, key = todayKey()) {
    return this.commit(() => {
      const d = this.ensureDay(key);
      d.meals = d.meals.filter((m) => m.id !== id);
    }, 'diet');
  },

  updateMealItem(id, patch, key = todayKey()) {
    return this.commit(() => {
      const d = this.ensureDay(key);
      const m = d.meals.find((x) => x.id === id);
      if (m) Object.assign(m, patch);
    }, 'diet');
  },

  markRecent(foodId) {
    const s = this.state;
    s.recent = [foodId, ...s.recent.filter((x) => x !== foodId)].slice(0, 24);
  },

  toggleFavorite(foodId) {
    return this.commit((s) => {
      s.favorites = s.favorites.includes(foodId)
        ? s.favorites.filter((x) => x !== foodId)
        : [foodId, ...s.favorites].slice(0, 40);
    }, 'foods');
  },

  addFood(food) {
    return this.commit((s) => {
      s.foods = [food, ...s.foods];
    }, 'foods');
  },

  /* ---------- 饮水 ---------- */

  setWater(ml) {
    return this.commit(() => {
      this.ensureDay(todayKey()).water = Math.max(0, Math.round(ml));
    }, 'water');
  },

  /* ---------- 体重 ---------- */

  logBody({ key = todayKey(), weight, bodyFat }) {
    return this.commit((s) => {
      const d = this.ensureDay(key);
      if (num(weight) > 0) {
        d.weight = round(num(weight), 1);
        s.profile.weight = d.weight;
      }
      if (num(bodyFat) > 0) d.bodyFat = round(num(bodyFat), 1);
    }, 'body');
  },

  /* ---------- 训练 ---------- */

  startSession(template) {
    const session = {
      id: uid('s'),
      name: template.name,
      templateId: template.id || null,
      start: Date.now(),
      exercises: template.exercises.map((e) => ({
        id: uid('e'),
        name: e.name,
        targetSets: e.sets,
        targetReps: e.reps,
        sets: Array.from({ length: e.sets }, (_, i) => ({
          id: uid('set'),
          weight: num(e.weight),
          reps: num(e.reps),
          done: false,
        })),
      })),
    };
    return this.commit((s) => {
      s.session = session;
    }, 'session');
  },

  session() {
    return this.state.session;
  },

  updateSession(fn) {
    return this.commit((s) => {
      if (s.session) fn(s.session);
    }, 'session');
  },

  finishSession() {
    const s = this.state;
    const ses = s.session;
    if (!ses) return null;
    const sets = ses.exercises.flatMap((e) =>
      e.sets.filter((x) => x.done).map((x) => ({ exercise: e.name, weight: num(x.weight), reps: num(x.reps), done: true })),
    );
    const workout = {
      id: ses.id,
      name: ses.name,
      templateId: ses.templateId,
      start: ses.start,
      end: Date.now(),
      sets,
    };
    this.commit((st) => {
      const d = this.ensureDay(todayKey());
      d.workouts.push(workout);
      st.session = null;
    }, 'session');
    return workout;
  },

  cancelSession() {
    return this.commit((s) => {
      s.session = null;
    }, 'session');
  },

  saveTemplate(tpl) {
    return this.commit((s) => {
      const i = s.templates.findIndex((t) => t.id === tpl.id);
      if (i >= 0) s.templates[i] = tpl;
      else s.templates.push(tpl);
    }, 'templates');
  },

  deleteTemplate(id) {
    return this.commit((s) => {
      s.templates = s.templates.filter((t) => t.id !== id);
    }, 'templates');
  },

  /* ---------- 设置 ---------- */

  updateGoals(patch) {
    return this.commit((s) => Object.assign(s.goals, patch), 'goals');
  },

  updateProfile(patch) {
    return this.commit((s) => Object.assign(s.profile, patch), 'profile');
  },

  updateSettings(patch) {
    return this.commit((s) => Object.assign(s.settings, patch), 'settings');
  },

  exportJSON() {
    const copy = JSON.parse(JSON.stringify(this.state));
    // 备份文件不包含 API Key，避免明文泄露
    if (copy.settings?.ai) {
      copy.settings.ai.apiKey = '';
      copy.settings.ai._stripped = true;
    }
    return JSON.stringify({ app: 'FitLog', exportedAt: new Date().toISOString(), data: copy }, null, 2);
  },

  importJSON(obj) {
    const data = obj?.data || obj;
    if (!data || typeof data !== 'object' || !data.days) throw new Error('文件格式不正确');
    // 导入时保留本机已填写的 Key，避免备份覆盖后需要重新配置
    const keepKey = this.state?.settings?.ai?.apiKey;
    if (data.settings?.ai && keepKey) data.settings.ai.apiKey = keepKey;
    this.replace(data, 'import');
  },
};

function addDaysLocal(key, n) {
  const [y, m, d] = key.split('-').map(Number);
  const dt = new Date(y, m - 1, d);
  dt.setDate(dt.getDate() + n);
  return `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, '0')}-${String(dt.getDate()).padStart(2, '0')}`;
}

function hasRecord(day) {
  if (!day) return false;
  return (day.meals?.length || 0) + (day.workouts?.length || 0) + (num(day.water) > 0 ? 1 : 0) + (num(day.weight) > 0 ? 1 : 0) > 0;
}

export { MEAL_SLOTS, addDaysLocal };
