const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

Page({
  data: { templates: [], history: [], showForm: false, form: { name: '', minutes: '', energy: '' } },

  onShow() { this.refresh() },

  refresh() {
    const s = store.load()
    const history = []
    Object.keys(s.days).forEach(key => {
      (s.days[key].workouts || []).forEach(w => {
        history.push({
          id: w.id,
          key,
          name: w.name,
          dateLabel: Fmt.shortDate(key) + ' ' + Fmt.weekday(key),
          detail: detailText(w),
        })
      })
    })
    history.sort((a, b) => (a.key < b.key ? 1 : -1))
    this.setData({
      templates: s.templates.map(t => ({
        id: t.id,
        name: t.name,
        detail: t.exercises.length + ' 个动作 · 约 ' + Math.max(15, t.exercises.reduce((a, e) => a + e.sets, 0) * 3) + ' 分钟',
      })),
      history: history.slice(0, 20),
    })
  },

  openForm(e) {
    const name = (e.currentTarget.dataset.name || '')
    this.setData({ showForm: true, form: { name, minutes: '', energy: '' } })
  },
  closeForm() { this.setData({ showForm: false }) },
  noop() {},
  onInput(e) {
    const field = e.currentTarget.dataset.field
    const form = Object.assign({}, this.data.form)
    form[field] = e.detail.value
    this.setData({ form })
  },

  saveWorkout() {
    const f = this.data.form
    const minutes = parseFloat(f.minutes) || 0
    const energy = parseFloat(f.energy) || 0
    if (minutes <= 0 && energy <= 0) { wx.showToast({ title: '填时长或消耗', icon: 'none' }); return }
    const name = (f.name || '').trim() || '训练'
    store.addWorkout({
      name,
      start: Date.now() - minutes * 60000,
      end: Date.now(),
      minutes: Math.round(minutes),
      energyKcal: energy > 0 ? energy : null,
      source: '手动记录',
    })
    this.setData({ showForm: false })
    this.refresh()
    wx.showToast({ title: '已记录', icon: 'success' })
  },

  tapHistory(e) {
    const id = e.currentTarget.dataset.id
    const key = e.currentTarget.dataset.key
    wx.showActionSheet({
      itemList: ['删除这条记录'],
      success: res => {
        if (res.tapIndex === 0) {
          store.removeWorkout(id, key)
          this.refresh()
        }
      },
    })
  },
})

function detailText(w) {
  const parts = []
  if (w.minutes) parts.push(w.minutes + ' 分钟')
  else if (w.start && w.end) parts.push(Fmt.duration((w.end - w.start) / 1000))
  if (w.energyKcal) parts.push(Math.round(w.energyKcal) + ' kcal')
  if (w.sets && w.sets.length) parts.push(w.sets.length + ' 组')
  parts.push(w.source || 'App 内记录')
  return parts.join(' · ')
}
