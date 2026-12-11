const store = require('../../utils/store')
const coach = require('../../utils/coach')
const Fmt = require('../../utils/fmt')

Page({
  data: { span: 7, summary: {}, bars: [], target: 0, streak: 0, backupTip: '' },

  onShow() { this.refresh() },

  refresh() {
    const s = store.load()
    const summary = store.periodSummary(this.data.span)
    const days = 7
    const rows = []
    let max = 1
    for (let i = 0; i < days; i++) {
      const key = Fmt.addDays(store.todayKey(), -(days - 1 - i))
      const kcal = Math.round(store.nutrition(key).kcal)
      max = Math.max(max, kcal)
      rows.push({ key, kcal, label: Fmt.shortDate(key), isToday: key === store.todayKey() })
    }
    const target = s.goals.kcal
    max = Math.max(max, target)
    const bars = rows.map(r => Object.assign({}, r, {
      height: Math.max(4, Math.round((r.kcal / max) * 100)),
      targetHeight: Math.round((target / max) * 100),
    }))
    this.setData({
      summary,
      bars,
      target,
      streak: store.streak(),
    })
  },

  switchSpan(e) {
    this.setData({ span: Number(e.currentTarget.dataset.span) })
    this.refresh()
  },

  exportData() {
    const text = store.exportJSON()
    const name = 'fitlog-backup-' + store.todayKey().replace(/-/g, '') + '.json'
    const path = wx.env.USER_DATA_PATH + '/' + name
    try {
      wx.getFileSystemManager().writeFileSync(path, text, 'utf8')
      if (wx.shareFileMessage) {
        wx.shareFileMessage({ filePath: path, fileName: name })
      } else {
        wx.setClipboardData({ data: text })
      }
    } catch (err) {
      wx.setClipboardData({ data: text })
      wx.showToast({ title: '已复制到剪贴板', icon: 'none' })
    }
  },

  importData() {
    wx.chooseMessageFile({
      count: 1,
      type: 'file',
      extension: ['json'],
      success: res => {
        const file = res.tempFiles[0]
        try {
          const text = wx.getFileSystemManager().readFileSync(file.path, 'utf8')
          store.importJSON(text)
          this.refresh()
          wx.showToast({ title: '导入成功', icon: 'success' })
        } catch (err) {
          wx.showToast({ title: '文件格式不对', icon: 'none' })
        }
      },
    })
  },
})
