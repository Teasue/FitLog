const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

Page({
  data: {
    templates: [],
    history: [],
    session: null,
    undoName: '',
    detail: null,
    showForm: false,
    form: { name: '', minutes: '', energy: '' },
  },

  onShow() { this.refresh() },

  refresh() {
    const s = store.load()
    const session = store.session()
    const history = []
    Object.keys(s.days).forEach(key => {
      (s.days[key].workouts || []).forEach(w => {
        history.push({
          id: w.id,
          key,
          name: w.name,
          dateLabel: Fmt.shortDate(key) + ' ' + Fmt.weekday(key),
          detail: detailText(w),
          raw: w,
        })
      })
    })
    history.sort((a, b) => (a.key < b.key ? 1 : -1))
    this.setData({
      session: session ? { name: session.name, count: session.exercises.length } : null,
      templates: s.templates.map(t => ({
        id: t.id,
        name: t.name,
        detail: t.exercises.length + ' 个动作 · 约 ' + Math.max(15, t.exercises.reduce((a, e) => a + e.sets, 0) * 3) + ' 分钟',
      })),
      history: history.slice(0, 20),
    })
  },

  // 开始 / 继续训练
  startTemplate(e) {
    const id = e.currentTarget.dataset.id
    const t = store.load().templates.find(x => x.id === id)
    if (!t) return
    store.startSession(t)
    wx.navigateTo({ url: '/pages/session/session' })
  },

  startFree() {
    store.startFreeSession()
    wx.navigateTo({ url: '/pages/session/session' })
  },

  resumeSession() {
    wx.navigateTo({ url: '/pages/session/session' })
  },

  newTemplate() { wx.navigateTo({ url: '/pages/template/template' }) },

  templateMenu(e) {
    const id = e.currentTarget.dataset.id
    wx.showActionSheet({
      itemList: ['编辑模板', '开始训练', '删除模板'],
      success: res => {
        if (res.tapIndex === 0) wx.navigateTo({ url: '/pages/template/template?id=' + id })
        else if (res.tapIndex === 1) this.startTemplate({ currentTarget: { dataset: { id } } })
        else {
          store.deleteTemplate(id)
          this.refresh()
          wx.showToast({ title: '已删除模板', icon: 'none' })
        }
      },
    })
  },

  // 历史
  openHistory(e) {
    const id = e.currentTarget.dataset.id
    const item = this.data.history.find(h => h.id === id)
    if (!item) return
    const w = item.raw
    const groups = {}
    ;(w.sets || []).forEach(set => {
      if (!groups[set.exercise]) groups[set.exercise] = { name: set.exercise, sets: 0, volume: 0, best: 0 }
      groups[set.exercise].sets++
      groups[set.exercise].volume += set.weight * set.reps
      groups[set.exercise].best = Math.max(groups[set.exercise].best, set.weight)
    })
    this.setData({
      detail: {
        id: w.id,
        key: item.key,
        name: w.name,
        dateLabel: item.dateLabel,
        minutes: w.minutes || (w.start && w.end ? Math.round((w.end - w.start) / 60000) : 0),
        sets: (w.sets || []).length,
        volume: Math.round(w.volume || 0),
        energy: w.energyKcal ? Math.round(w.energyKcal) : 0,
        groups: Object.keys(groups).map(k => groups[k]),
      },
    })
  },

  closeDetail() { this.setData({ detail: null }) },
  noop() {},

  deleteDetail() {
    const d = this.data.detail
    if (!d) return
    store.removeWorkout(d.id, d.key)
    this.setData({ detail: null, undoName: d.name })
    this.refresh()
    if (this._undoTimer) clearTimeout(this._undoTimer)
    this._undoTimer = setTimeout(() => this.setData({ undoName: '' }), 8000)
  },

  undoDelete() {
    if (store.undoRemoveWorkout()) {
      this.setData({ undoName: '' })
      this.refresh()
      wx.showToast({ title: '已恢复', icon: 'success' })
    }
  },

  // 手动记录（无组数据）
  openForm(e) {
    const name = (e.currentTarget.dataset.name || '')
    this.setData({ showForm: true, form: { name, minutes: '', energy: '' } })
  },
  closeForm() { this.setData({ showForm: false }) },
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
})

function detailText(w) {
  const parts = []
  if (w.minutes) parts.push(w.minutes + ' 分钟')
  else if (w.start && w.end) parts.push(Fmt.duration((w.end - w.start) / 1000))
  if (w.sets && w.sets.length) parts.push(w.sets.length + ' 组')
  if (w.volume) parts.push(Fmt.thousand(w.volume) + ' kg')
  if (w.energyKcal) parts.push(Math.round(w.energyKcal) + ' kcal')
  parts.push(w.source || '记录')
  return parts.join(' · ')
}
