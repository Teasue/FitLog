const store = require('../../utils/store')
const coach = require('../../utils/coach')

Page({
  data: {
    profile: {},
    goals: {},
    settings: {},
    activityNames: coach.ACTIVITY.map(a => a.name),
    activityIndex: 2,
    sexIndex: 0,
    restIndex: 1,
    creditIndex: 1,
    restOptions: [60, 90, 120],
    creditOptions: [0, 0.5, 1],
    creditNames: ['不回填', '吃回一半', '全额吃回'],
  },

  onShow() { this.refresh() },

  refresh() {
    const s = store.load()
    const activityIndex = Math.max(0, coach.ACTIVITY.findIndex(a => a.id === s.profile.activity))
    const restIndex = Math.max(0, this.data.restOptions.indexOf(Number(s.settings.restSeconds)))
    const creditIndex = Math.max(0, this.data.creditOptions.indexOf(Number(s.settings.workoutCredit)))
    this.setData({
      profile: s.profile,
      goals: s.goals,
      settings: s.settings,
      activityIndex,
      sexIndex: s.profile.sex === 'female' ? 1 : 0,
      restIndex,
      creditIndex,
    })
  },

  onProfileInput(e) {
    const field = e.currentTarget.dataset.field
    let value = e.detail.value
    if (['age', 'height', 'weight', 'targetWeight'].indexOf(field) >= 0) value = parseFloat(value) || 0
    store.setProfile({ [field]: value })
    this.setData({ ['profile.' + field]: value })
  },

  onSex(e) {
    const index = Number(e.detail.value)
    store.setProfile({ sex: index === 1 ? 'female' : 'male' })
    this.setData({ sexIndex: index, 'profile.sex': index === 1 ? 'female' : 'male' })
  },

  onActivity(e) {
    const index = Number(e.detail.value)
    store.setProfile({ activity: coach.ACTIVITY[index].id })
    this.setData({ activityIndex: index })
  },

  onGoalInput(e) {
    const field = e.currentTarget.dataset.field
    const value = parseFloat(e.detail.value) || 0
    store.setGoals({ [field]: value })
    this.setData({ ['goals.' + field]: value })
  },

  autoCalculate() {
    const goals = coach.autoGoals(store.load().profile)
    store.setGoals(goals)
    this.refresh()
    wx.showToast({ title: '已按资料重算', icon: 'success' })
  },

  onRest(e) {
    const index = Number(e.detail.value)
    store.updateSettings({ restSeconds: this.data.restOptions[index] })
    this.setData({ restIndex: index })
  },

  onCredit(e) {
    const index = Number(e.detail.value)
    store.updateSettings({ workoutCredit: this.data.creditOptions[index] })
    this.setData({ creditIndex: index })
  },

  exportData() {
    const text = store.exportJSON()
    const name = 'fitlog-backup-' + store.todayKey().replace(/-/g, '') + '.json'
    const path = wx.env.USER_DATA_PATH + '/' + name
    try {
      wx.getFileSystemManager().writeFileSync(path, text, 'utf8')
      if (wx.shareFileMessage) wx.shareFileMessage({ filePath: path, fileName: name })
      else { wx.setClipboardData({ data: text }); wx.showToast({ title: '已复制', icon: 'none' }) }
    } catch (e) {
      wx.setClipboardData({ data: text })
    }
  },

  copyBackup() {
    wx.setClipboardData({ data: store.exportJSON(), success: () => wx.showToast({ title: '备份文本已复制', icon: 'success' }) })
  },

  importClipboard() {
    wx.getClipboardData({
      success: res => {
        try {
          store.importJSON(res.data)
          this.refresh()
          wx.showToast({ title: '导入成功', icon: 'success' })
        } catch (e) {
          wx.showToast({ title: '剪贴板里不是备份文本', icon: 'none' })
        }
      },
    })
  },

  importData() {
    wx.chooseMessageFile({
      count: 1, type: 'file', extension: ['json'],
      success: res => {
        try {
          const text = wx.getFileSystemManager().readFileSync(res.tempFiles[0].path, 'utf8')
          store.importJSON(text)
          this.refresh()
          wx.showToast({ title: '导入成功', icon: 'success' })
        } catch (e) {
          wx.showToast({ title: '文件格式不对', icon: 'none' })
        }
      },
    })
  },

  clearAll() {
    wx.showModal({
      title: '清空全部数据？',
      content: '所有饮食、训练、体重记录都会被删除，无法恢复。建议先导出备份。',
      confirmText: '清空',
      confirmColor: '#F87171',
      success: res => {
        if (!res.confirm) return
        wx.removeStorageSync('fitlog.v1')
        store.load()
        this.refresh()
        wx.showToast({ title: '已清空', icon: 'success' })
      },
    })
  },
})
