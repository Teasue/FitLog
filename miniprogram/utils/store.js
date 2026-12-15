const Fmt = require('./fmt')
const Seed = require('./seed')

const STORAGE_KEY = 'fitlog.v1'

// 小程序里用 wx 存储；Node 里用内存（方便本地跑单测）
const storage = (typeof wx !== 'undefined' && wx.getStorageSync)
  ? { get: k => wx.getStorageSync(k), set: (k, v) => wx.setStorageSync(k, v) }
  : { mem: {}, get(k) { return this.mem[k] }, set(k, v) { this.mem[k] = v } }

let state = null

function uid() {
  return Date.now().toString(36) + Math.random().toString(36).slice(2, 8)
}

function makeFood(row) {
  return {
    id: uid(),
    name: row.name,
    kcal: row.kcal,
    p: row.p,
    c: row.c,
    f: row.f,
    base: row.base || 100,
    serving: row.serving || null,
    grams: row.grams || 0,
    isCustom: !!row.isCustom,
  }
}

// 把种子库新增的食物按名字补进现有数据（老用户升级用）
function mergeSeedFoods(state) {
  if (!state.foods) state.foods = []
  const known = {}
  state.foods.forEach(f => { known[f.name] = true })
  Seed.foods.forEach(row => {
    if (!known[row.name]) state.foods.push(makeFood(row))
  })
  return state
}

function defaults() {
  return {
    version: 1,
    profile: { name: '', sex: 'male', age: 28, height: 175, weight: 70, targetWeight: 65, activity: 'moderate' },
    goals: { kcal: 2200, protein: 150, carbs: 230, fat: 70, water: 2500, workoutsPerWeek: 4 },
    foods: Seed.foods.map(makeFood),
    favorites: [],
    recent: [],
    combos: [],
    templates: Seed.templates.map(t => ({ id: uid(), name: t.name, exercises: t.exercises })),
    days: {},
    settings: { theme: 'light', restSeconds: 90, workoutCredit: 0.5 },
  }
}

function load() {
  if (state) return state
  const raw = storage.get(STORAGE_KEY)
  if (raw && raw.version) {
    state = raw
    if (!state.foods || !state.foods.length) state.foods = Seed.foods.map(makeFood)
    else mergeSeedFoods(state)
  } else {
    state = defaults()
    save()
  }
  return state
}

function save() {
  storage.set(STORAGE_KEY, state)
}

function raw() { return load() }

function todayKey() { return Fmt.key() }

function day(k) {
  const s = load()
  return s.days[k] || { meals: [], workouts: [], water: 0 }
}

function ensureDay(k) {
  const s = load()
  if (!s.days[k]) s.days[k] = { meals: [], workouts: [], water: 0 }
  return s.days[k]
}

function nutrition(k) {
  const d = day(k)
  return d.meals.reduce((acc, m) => ({
    kcal: acc.kcal + (m.kcal || 0),
    p: acc.p + (m.p || 0),
    c: acc.c + (m.c || 0),
    f: acc.f + (m.f || 0),
  }), { kcal: 0, p: 0, c: 0, f: 0 })
}

function addMeal(item, k) {
  const target = k || todayKey()
  const d = ensureDay(target)
  const meal = Object.assign({ id: uid(), time: Date.now() }, item)
  d.meals.push(meal)
  if (meal.foodId) markRecent(meal.foodId)
  save()
  return meal
}

function removeMeal(id, k) {
  const d = ensureDay(k || todayKey())
  d.meals = d.meals.filter(m => m.id !== id)
  save()
}

function setWater(ml) {
  const d = ensureDay(todayKey())
  d.water = Math.max(0, Math.round(ml))
  save()
}

function logWeight(weight, bodyFat) {
  const key = todayKey()
  const d = ensureDay(key)
  if (weight > 0) { d.weight = Math.round(weight * 10) / 10; load().profile.weight = d.weight }
  if (bodyFat > 0) d.bodyFat = Math.round(bodyFat * 10) / 10
  save()
}

function addWorkout(workout, k) {
  const d = ensureDay(k || todayKey())
  d.workouts.push(Object.assign({ id: uid(), sets: [] }, workout))
  save()
}

function removeWorkout(id, k) {
  const target = k || todayKey()
  const d = ensureDay(target)
  const target_ = d.workouts.find(w => w.id === id)
  if (target_) pushDeleted(target_, target)
  d.workouts = d.workouts.filter(w => w.id !== id)
  save()
}

function undoRemoveWorkout() {
  const d = popDeleted()
  if (!d) return false
  ensureDay(d.key).workouts.push(d.workout)
  save()
  return true
}

// 训练消耗回填当日额度
function workoutEnergy(k) {
  return day(k || todayKey()).workouts.reduce((sum, w) => sum + (w.energyKcal || 0), 0)
}

function creditedKcal(k) {
  const ratio = Math.min(Math.max(load().settings.workoutCredit || 0, 0), 1)
  return Math.round(workoutEnergy(k) * ratio)
}

function kcalBudget(k) {
  return load().goals.kcal + creditedKcal(k)
}

function streak() {
  let cursor = todayKey()
  if (!hasContent(cursor)) cursor = Fmt.addDays(cursor, -1)
  let count = 0
  while (hasContent(cursor) && count < 400) {
    count++
    cursor = Fmt.addDays(cursor, -1)
  }
  return count
}

function hasContent(k) {
  const d = day(k)
  return (d.meals && d.meals.length > 0) || (d.workouts && d.workouts.length > 0) || (d.water || 0) > 0 || (d.weight || 0) > 0
}

function latestWeight() {
  const s = load()
  const keys = Object.keys(s.days).filter(k => (s.days[k].weight || 0) > 0).sort()
  if (!keys.length) return null
  const k = keys[keys.length - 1]
  return { key: k, value: s.days[k].weight, bodyFat: s.days[k].bodyFat }
}

function toggleFavorite(id) {
  const s = load()
  const i = s.favorites.indexOf(id)
  if (i >= 0) s.favorites.splice(i, 1)
  else s.favorites.unshift(id)
  save()
}

function markRecent(id) {
  const s = load()
  s.recent = [id].concat(s.recent.filter(x => x !== id)).slice(0, 24)
  save()
}

function addFood(food) {
  const s = load()
  s.foods.unshift(food)
  save()
}

function removeFood(id) {
  const s = load()
  s.foods = s.foods.filter(f => f.id !== id)
  s.favorites = s.favorites.filter(x => x !== id)
  s.recent = s.recent.filter(x => x !== id)
  save()
}

function saveTemplate(template) {
  const s = load()
  const list = s.templates
  const i = list.findIndex(t => t.id === template.id)
  if (i >= 0) list[i] = template
  else list.push(Object.assign({ id: uid() }, template))
  save()
}

function deleteTemplate(id) {
  const s = load()
  s.templates = s.templates.filter(t => t.id !== id)
  save()
}

// 进行中的训练
function session() { return load().session || null }

function startSession(template) {
  const s = load()
  const exercises = (template.exercises || []).map(e => ({
    id: uid(),
    name: e.name,
    targetSets: e.sets,
    targetReps: e.reps,
    sets: Array.from({ length: Math.max(1, e.sets) }, () => ({ id: uid(), weight: Number(e.weight) || 0, reps: Number(e.reps) || 0, done: false })),
  }))
  s.session = { id: uid(), name: template.name, start: Date.now(), exercises }
  save()
  return s.session
}

function startFreeSession() {
  const s = load()
  s.session = { id: uid(), name: '自由训练', start: Date.now(), exercises: [] }
  save()
  return s.session
}

function updateSession(fn) {
  const s = load()
  if (!s.session) return null
  fn(s.session)
  save()
  return s.session
}

function addExerciseToSession(name, sets, reps) {
  return updateSession(session => {
    session.exercises.push({
      id: uid(),
      name,
      targetSets: sets,
      targetReps: reps,
      sets: Array.from({ length: Math.max(1, sets) }, () => ({ id: uid(), weight: 0, reps: reps, done: false })),
    })
  })
}

function finishSession() {
  const s = load()
  const session = s.session
  if (!session) return null
  const sets = []
  session.exercises.forEach(ex => {
    ex.sets.forEach(set => {
      if (set.done) sets.push({ exercise: ex.name, weight: Number(set.weight) || 0, reps: Number(set.reps) || 0, done: true })
    })
  })
  const end = Date.now()
  const workout = {
    id: uid(),
    name: session.name,
    start: session.start,
    end,
    minutes: Math.max(1, Math.round((end - session.start) / 60000)),
    sets,
    volume: sets.reduce((a, set) => a + set.weight * set.reps, 0),
    source: 'App 内训练',
  }
  const key = todayKey()
  const day = ensureDay(key)
  day.workouts.push(workout)
  s.session = null
  save()
  return workout
}

function cancelSession() {
  const s = load()
  s.session = null
  save()
}

// 某动作上一次的表现（渐进超负荷提示）
function lastPerformance(exercise, beforeKey) {
  const s = load()
  const start = beforeKey || todayKey()
  for (let offset = 1; offset <= 120; offset++) {
    const key = Fmt.addDays(start, -offset)
    const log = s.days[key]
    if (!log) continue
    for (let i = (log.workouts || []).length - 1; i >= 0; i--) {
      const w = log.workouts[i]
      const matched = (w.sets || []).filter(set => set.done && String(set.exercise).trim() === String(exercise).trim())
      if (!matched.length) continue
      const best = matched.reduce((a, b) => (b.weight > a.weight ? b : a), matched[0])
      return { key, sets: matched.length, weight: best.weight, reps: best.reps }
    }
  }
  return null
}

// 最近删除的训练（撤销用）
function pushDeleted(workout, key) {
  load().deletedWorkout = { workout, key, at: Date.now() }
  save()
}

function popDeleted() {
  const s = load()
  const d = s.deletedWorkout
  s.deletedWorkout = null
  save()
  return d
}

// 常用组合
function saveCombo(name, items) {
  const s = load()
  const payload = {
    id: uid(),
    name: name || '组合',
    items: items.map(m => ({ name: m.name, grams: m.grams || 0, kcal: m.kcal, p: m.p, c: m.c, f: m.f, foodId: m.foodId || null })),
  }
  s.combos = [payload].concat(s.combos || []).slice(0, 30)
  save()
  return payload
}

function applyCombo(comboId, key, slot) {
  const combo = (load().combos || []).find(c => c.id === comboId)
  if (!combo) return 0
  const target = key || todayKey()
  combo.items.forEach(item => {
    addMeal({
      slot, name: item.name, grams: item.grams,
      kcal: item.kcal, p: item.p, c: item.c, f: item.f, foodId: item.foodId,
    }, target)
  })
  return combo.items.length
}

function removeCombo(id) {
  const s = load()
  s.combos = (s.combos || []).filter(c => c.id !== id)
  save()
}

// 复制某天的饮食到另一天
function copyMeals(fromKey, toKey) {
  const from = day(fromKey)
  if (!from.meals || !from.meals.length) return 0
  const target = ensureDay(toKey)
  from.meals.forEach(m => {
    target.meals.push(Object.assign({}, m, { id: uid(), time: Date.now() }))
  })
  save()
  return from.meals.length
}

function setGoals(goals) {
  load().goals = Object.assign(load().goals, goals)
  save()
}

function setProfile(profile) {
  load().profile = Object.assign(load().profile, profile)
  save()
}

function updateSettings(patch) {
  load().settings = Object.assign(load().settings, patch)
  save()
}

function exportJSON() {
  return JSON.stringify(load(), null, 2)
}

function importJSON(text) {
  const incoming = JSON.parse(text)
  if (!incoming || !incoming.version) throw new Error('不是 FitLog 备份文件')
  state = incoming
  if (!state.foods || !state.foods.length) state.foods = Seed.foods.map(makeFood)
  else mergeSeedFoods(state)
  save()
  return true
}

function periodSummary(span) {
  const s = load()
  const keys = []
  for (let i = 0; i < span; i++) keys.push(Fmt.addDays(todayKey(), -(span - 1 - i)))
  const logged = keys.map(day).filter(d => d.meals && d.meals.length > 0)
  const avg = logged.length
    ? logged.reduce((a, d) => a + d.meals.reduce((x, m) => x + (m.kcal || 0), 0), 0) / logged.length
    : 0
  const pAvg = logged.length
    ? logged.reduce((a, d) => a + d.meals.reduce((x, m) => x + (m.p || 0), 0), 0) / logged.length
    : 0
  const cAvg = logged.length
    ? logged.reduce((a, d) => a + d.meals.reduce((x, m) => x + (m.c || 0), 0), 0) / logged.length
    : 0
  const fAvg = logged.length
    ? logged.reduce((a, d) => a + d.meals.reduce((x, m) => x + (m.f || 0), 0), 0) / logged.length
    : 0
  const trainingDays = keys.map(day).filter(d => d.workouts && d.workouts.length > 0).length
  const volume = keys.map(day).reduce((a, d) => a + (d.workouts || []).reduce((x, w) => x + (w.volume || 0), 0), 0)
  return {
    span,
    loggedDays: logged.length,
    kcalAvg: Math.round(avg),
    proteinAvg: Math.round(pAvg),
    carbAvg: Math.round(cAvg),
    fatAvg: Math.round(fAvg),
    trainingDays,
    volume: Math.round(volume),
    streak: streak(),
  }
}

module.exports = {
  load, save, raw, uid,
  todayKey, day, ensureDay, nutrition, hasContent,
  addMeal, removeMeal, setWater, logWeight,
  addWorkout, removeWorkout, undoRemoveWorkout, workoutEnergy, creditedKcal, kcalBudget,
  saveTemplate, deleteTemplate, session, startSession, startFreeSession, updateSession,
  addExerciseToSession, finishSession, cancelSession, lastPerformance,
  streak, latestWeight,
  toggleFavorite, markRecent, addFood, removeFood,
  saveCombo, applyCombo, removeCombo, copyMeals,
  setGoals, setProfile, updateSettings,
  exportJSON, importJSON, periodSummary,
}
