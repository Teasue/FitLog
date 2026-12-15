const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

Page({
  data: {
    session: null,
    elapsed: '00:00',
    restLeft: 0,
    restTotal: 0,
    restPct: 0,
    showAdd: false,
    form: { name: '', sets: '3', reps: '10' },
    totalSets: 0,
    doneSets: 0,
    volume: 0,
    summary: null,
  },

  onLoad() {
    const s = store.session()
    if (!s) { wx.navigateBack(); return }
    this.sync()
    this.startTicker()
  },

  onUnload() { this.stopTicker() },

  sync() {
    const s = store.session()
    if (!s) return
    const exercises = s.exercises.map(ex => {
      const last = store.lastPerformance(ex.name, store.todayKey())
      return {
        id: ex.id,
        name: ex.name,
        target: '目标 ' + ex.targetSets + ' 组 × ' + ex.targetReps + ' 次',
        hint: last ? hintText(last) : '',
        done: ex.sets.filter(x => x.done).length,
        total: ex.sets.length,
        sets: ex.sets.map((set, i) => ({
          id: set.id,
          index: i + 1,
          weight: String(set.weight || ''),
          reps: String(set.reps || ''),
          done: !!set.done,
        })),
      }
    })
    const allSets = s.exercises.reduce((a, ex) => a.concat(ex.sets), [])
    const done = allSets.filter(x => x.done)
    this.setData({
      session: { id: s.id, name: s.name },
      exercises,
      totalSets: allSets.length,
      doneSets: done.length,
      volume: Math.round(done.reduce((a, x) => a + (Number(x.weight) || 0) * (Number(x.reps) || 0), 0)),
    })
    this.updateElapsed()
  },

  startTicker() {
    this.stopTicker()
    this._timer = setInterval(() => {
      this.updateElapsed()
      this.updateRest()
    }, 1000)
  },

  stopTicker() {
    if (this._timer) { clearInterval(this._timer); this._timer = null }
  },

  updateElapsed() {
    const s = store.session()
    if (!s) return
    const total = Math.max(0, Math.floor((Date.now() - s.start) / 1000))
    const mm = String(Math.floor(total / 60)).padStart(2, '0')
    const ss = String(total % 60).padStart(2, '0')
    this.setData({ elapsed: mm + ':' + ss })
  },

  updateRest() {
    if (!this._restEnd) return
    const left = Math.max(0, Math.ceil((this._restEnd - Date.now()) / 1000))
    if (left <= 0) {
      this._restEnd = null
      this.setData({ restLeft: 0, restPct: 0 })
      if (wx.vibrateShort) wx.vibrateShort({ type: 'medium' })
      return
    }
    this.setData({ restLeft: left, restPct: this.data.restTotal > 0 ? Math.round((1 - left / this.data.restTotal) * 100) : 0 })
  },

  beginRest() {
    const seconds = Number(store.load().settings.restSeconds) || 90
    this._restEnd = Date.now() + seconds * 1000
    this.setData({ restTotal: seconds, restLeft: seconds, restPct: 0 })
  },

  addRest() {
    if (!this._restEnd) return
    this._restEnd += 15000
    this.updateRest()
  },

  skipRest() {
    this._restEnd = null
    this.setData({ restLeft: 0, restPct: 0 })
  },

  toggleSet(e) {
    const exId = e.currentTarget.dataset.ex
    const setId = e.currentTarget.dataset.set
    let justDone = false
    store.updateSession(session => {
      const ex = session.exercises.find(x => x.id === exId)
      if (!ex) return
      const set = ex.sets.find(x => x.id === setId)
      if (!set) return
      set.done = !set.done
      justDone = set.done
    })
    if (justDone) this.beginRest()
    this.sync()
  },

  onSetInput(e) {
    const { ex, set, field } = e.currentTarget.dataset
    const value = e.detail.value
    store.updateSession(session => {
      const exercise = session.exercises.find(x => x.id === ex)
      if (!exercise) return
      const target = exercise.sets.find(x => x.id === set)
      if (!target) return
      target[field] = Number(value) || 0
    })
    // 只更新这一格显示的文字，不整体 sync —— 否则用户输入的「60.」会被回写成「60」，
    // 小数点就被吃掉了（2026-12-15 修）
    const exercises = this.data.exercises.map(item => {
      if (item.id !== ex) return item
      return Object.assign({}, item, {
        sets: item.sets.map(s => (s.id === set ? Object.assign({}, s, { [field]: value }) : s)),
      })
    })
    const session = store.session()
    const allSets = (session ? session.exercises : []).reduce((a, e) => a.concat(e.sets), [])
    const done = allSets.filter(s => s.done)
    this.setData({
      exercises,
      totalSets: allSets.length,
      doneSets: done.length,
      volume: Math.round(done.reduce((a, s) => a + (Number(s.weight) || 0) * (Number(s.reps) || 0), 0)),
    })
  },

  addSet(e) {
    const exId = e.currentTarget.dataset.ex
    store.updateSession(session => {
      const ex = session.exercises.find(x => x.id === exId)
      if (!ex) return
      const last = ex.sets[ex.sets.length - 1] || { weight: 0, reps: ex.targetReps }
      ex.sets.push({ id: store.uid(), weight: last.weight, reps: last.reps, done: false })
    })
    this.sync()
  },

  removeExercise(e) {
    const exId = e.currentTarget.dataset.ex
    wx.showModal({
      title: '删除这个动作？',
      success: res => {
        if (!res.confirm) return
        store.updateSession(session => {
          session.exercises = session.exercises.filter(x => x.id !== exId)
        })
        this.sync()
      },
    })
  },

  openAdd() { this.setData({ showAdd: true, form: { name: '', sets: '3', reps: '10' } }) },
  closeAdd() { this.setData({ showAdd: false }) },
  noop() {},
  onFormInput(e) {
    const field = e.currentTarget.dataset.field
    const form = Object.assign({}, this.data.form)
    form[field] = e.detail.value
    this.setData({ form })
  },
  confirmAdd() {
    const f = this.data.form
    const name = (f.name || '').trim()
    if (!name) { wx.showToast({ title: '填动作名', icon: 'none' }); return }
    store.addExerciseToSession(name, Number(f.sets) || 3, Number(f.reps) || 10)
    this.setData({ showAdd: false })
    this.sync()
  },

  finish() {
    const workout = store.finishSession()
    if (!workout) return
    this.stopTicker()
    wx.showModal({
      title: '训练完成',
      content: '时长 ' + workout.minutes + ' 分钟 · ' + workout.sets.length + ' 组 · ' + Fmt.thousand(workout.volume) + ' kg',
      showCancel: false,
      success: () => wx.navigateBack(),
    })
  },

  cancel() {
    wx.showModal({
      title: '放弃这次训练？',
      content: '已经记录的组数不会保存。',
      confirmText: '放弃',
      confirmColor: '#F87171',
      success: res => {
        if (!res.confirm) return
        store.cancelSession()
        this.stopTicker()
        wx.navigateBack()
      },
    })
  },
})

function hintText(last) {
  let text = '上次 ' + last.weight + 'kg×' + last.reps + '×' + last.sets + '（' + Fmt.shortDate(last.key) + '）'
  if (last.weight > 0) {
    const step = last.weight >= 40 ? 2.5 : (last.weight >= 10 ? 1 : 0.5)
    text += ' · 试试 ' + (Math.round((last.weight + step) * 10) / 10) + 'kg'
  }
  return text
}
