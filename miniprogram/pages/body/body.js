const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

Page({
  data: { weight: '', bodyFat: '', latest: null, goal: 0, bmi: '', diffText: '', water: 0, waterGoal: 0, waterPct: 0 },

  onShow() { this.refresh() },

  refresh() {
    const s = store.load()
    const d = store.day(store.todayKey())
    const latest = store.latestWeight()
    const h = s.profile.height / 100
    let bmi = ''
    let diffText = ''
    if (latest) {
      bmi = h > 0 ? (latest.value / (h * h)).toFixed(1) : ''
      const diff = Math.round((latest.value - s.profile.targetWeight) * 10) / 10
      diffText = diff > 0 ? '还差 ' + diff + ' kg' : (diff < 0 ? '还需增加 ' + Math.abs(diff) + ' kg' : '已达成')
    }
    const goal = s.goals.water
    this.setData({
      weight: d.weight ? String(d.weight) : '',
      bodyFat: d.bodyFat ? String(d.bodyFat) : '',
      latest: latest ? { value: latest.value, key: latest.key, label: Fmt.relDay(latest.key) } : null,
      goal: s.profile.targetWeight,
      bmi,
      diffText,
      water: d.water || 0,
      waterGoal: goal,
      waterPct: goal > 0 ? Math.min(100, Math.round(((d.water || 0) / goal) * 100)) : 0,
    })
  },

  onWeight(e) { this.setData({ weight: e.detail.value }) },
  onBodyFat(e) { this.setData({ bodyFat: e.detail.value }) },

  saveBody() {
    const w = parseFloat(this.data.weight)
    const f = parseFloat(this.data.bodyFat)
    if (!(w > 0) && !(f > 0)) { wx.showToast({ title: '请输入数值', icon: 'none' }); return }
    store.logWeight(w, f)
    this.refresh()
    wx.showToast({ title: '已保存', icon: 'success' })
  },

  addWater() {
    const d = store.day(store.todayKey())
    store.setWater((d.water || 0) + 100)
    this.refresh()
  },
  subWater() {
    const d = store.day(store.todayKey())
    store.setWater(Math.max(0, (d.water || 0) - 100))
    this.refresh()
  },
})
