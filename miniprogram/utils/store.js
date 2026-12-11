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
    isCustom: !!row.isCustom,
  }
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
  const d = ensureDay(k || todayKey())
  d.workouts = d.workouts.filter(w => w.id !== id)
  save()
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
  const trainingDays = keys.map(day).filter(d => d.workouts && d.workouts.length > 0).length
  const volume = keys.map(day).reduce((a, d) => a + (d.workouts || []).reduce((x, w) => x + (w.volume || 0), 0), 0)
  return {
    span,
    loggedDays: logged.length,
    kcalAvg: Math.round(avg),
    proteinAvg: Math.round(pAvg),
    trainingDays,
    volume: Math.round(volume),
    streak: streak(),
  }
}

module.exports = {
  load, save, raw, uid,
  todayKey, day, ensureDay, nutrition, hasContent,
  addMeal, removeMeal, setWater, logWeight,
  addWorkout, removeWorkout, workoutEnergy, creditedKcal, kcalBudget,
  streak, latestWeight,
  toggleFavorite, markRecent, addFood, removeFood,
  setGoals, setProfile, updateSettings,
  exportJSON, importJSON, periodSummary,
}
