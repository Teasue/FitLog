const store = require('../../utils/store')

Page({
  data: { id: '', name: '', exercises: [] },

  onLoad(options) {
    if (options.id) {
      const t = store.load().templates.find(x => x.id === options.id)
      if (t) {
        this.setData({
          id: t.id,
          name: t.name,
          exercises: t.exercises.map(e => ({ name: e.name, sets: String(e.sets), reps: String(e.reps) })),
        })
        wx.setNavigationBarTitle({ title: '编辑模板' })
        return
      }
    }
    this.setData({ exercises: [{ name: '', sets: '3', reps: '10' }] })
    wx.setNavigationBarTitle({ title: '新建模板' })
  },

  onName(e) { this.setData({ name: e.detail.value }) },

  onExerciseInput(e) {
    const { index, field } = e.currentTarget.dataset
    const exercises = this.data.exercises.slice()
    exercises[index][field] = e.detail.value
    this.setData({ exercises })
  },

  addExercise() {
    this.setData({ exercises: this.data.exercises.concat([{ name: '', sets: '3', reps: '10' }]) })
  },

  removeExercise(e) {
    const index = e.currentTarget.dataset.index
    const exercises = this.data.exercises.slice()
    exercises.splice(index, 1)
    this.setData({ exercises })
  },

  save() {
    const name = (this.data.name || '').trim()
    if (!name) { wx.showToast({ title: '填模板名', icon: 'none' }); return }
    const exercises = this.data.exercises
      .map(e => ({ name: (e.name || '').trim(), sets: Number(e.sets) || 3, reps: Number(e.reps) || 10 }))
      .filter(e => e.name)
    if (!exercises.length) { wx.showToast({ title: '至少一个动作', icon: 'none' }); return }
    store.saveTemplate({ id: this.data.id || store.uid(), name, exercises })
    wx.showToast({ title: '已保存', icon: 'success' })
    setTimeout(() => wx.navigateBack(), 400)
  },

  remove() {
    if (!this.data.id) return
    wx.showModal({
      title: '删除这个模板？',
      success: res => {
        if (!res.confirm) return
        store.deleteTemplate(this.data.id)
        wx.navigateBack()
      },
    })
  },
})
