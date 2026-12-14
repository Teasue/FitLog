const store = require('../../utils/store')
const coach = require('../../utils/coach')
const Fmt = require('../../utils/fmt')

function greeting() {
  const h = new Date().getHours()
  if (h < 6) return '夜深了'
  if (h < 11) return '早上好'
  if (h < 14) return '中午好'
  if (h < 18) return '下午好'
  return '晚上好'
}

Page({
  data: {
    name: '', greeting: '', streak: 0,
    budget: 0, kcal: 0, left: 0, kcalPct: 0,
    protein: 0, carbs: 0, fat: 0,
    goals: {}, proteinPct: 0, carbPct: 0, fatPct: 0,
    water: 0, waterPct: 0,
    score: 0, headline: '', insights: [], focus: '',
    mealCount: 0, workoutCount: 0, credited: 0,
  },

  onShow() { this.refresh() },

  refresh() {
    const s = store.load()
    const key = store.todayKey()
    const n = store.nutrition(key)
    const d = store.day(key)
    const budget = store.kcalBudget()
    const a = coach.analyze(store)
    const goals = s.goals
    const pct = (v, total) => (total > 0 ? Math.min(100, Math.round((v / total) * 100)) : 0)

    this.setData({
      name: s.profile.name || '',
      greeting: greeting(),
      streak: store.streak(),
      budget,
      credited: store.creditedKcal(),
      kcal: Math.round(n.kcal),
      left: Math.round(budget - n.kcal),
      kcalPct: pct(n.kcal, budget),
      protein: Math.round(n.p), carbs: Math.round(n.c), fat: Math.round(n.f),
      goals,
      proteinPct: pct(n.p, goals.protein),
      carbPct: pct(n.c, goals.carbs),
      fatPct: pct(n.f, goals.fat),
      water: d.water || 0,
      waterPct: pct(d.water || 0, goals.water),
      score: a.score,
      headline: a.headline,
      insights: (a.insights || []).slice(0, 2),
      focus: coach.todayFocus(store).join(' · '),
      mealCount: (d.meals || []).length,
      workoutCount: (d.workouts || []).length,
    })
  },

  addWater() {
    const d = store.day(store.todayKey())
    store.setWater((d.water || 0) + 100)
    this.refresh()
    wx.showToast({ title: '+100 ml', icon: 'none' })
  },

  logWeight() {
    wx.showModal({
      title: '记录体重',
      editable: true,
      placeholderText: '例如 68.5',
      success: res => {
        if (!res.confirm) return
        const value = parseFloat(res.content)
        if (!(value > 0)) { wx.showToast({ title: '请输入数字', icon: 'none' }); return }
        store.logWeight(value)
        this.refresh()
        wx.showToast({ title: '已记录', icon: 'success' })
      },
    })
  },

  goDiet() { wx.switchTab({ url: '/pages/diet/diet' }) },
  goTrain() { wx.switchTab({ url: '/pages/train/train' }) },
  goBody() { wx.switchTab({ url: '/pages/body/body' }) },
  goSettings() { wx.navigateTo({ url: '/pages/settings/settings' }) },
  goCoach() { wx.navigateTo({ url: '/pages/coach/coach' }) },
})
