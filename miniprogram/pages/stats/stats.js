const store = require('../../utils/store')
const coach = require('../../utils/coach')
const Fmt = require('../../utils/fmt')

Page({
  data: { span: 7, summary: {}, bars: [], target: 0, streak: 0, macros: [], heat: [], report: '' },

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
    // 宏量结构（按热量占比）
    const pKcal = summary.proteinAvg * 4
    const cKcal = summary.carbAvg * 4
    const fKcal = summary.fatAvg * 9
    const totalKcal = Math.max(1, pKcal + cKcal + fKcal)
    const macros = [
      { name: '蛋白质', grams: summary.proteinAvg, pct: Math.round((pKcal / totalKcal) * 100), color: '#4FC3F7' },
      { name: '碳水', grams: summary.carbAvg, pct: Math.round((cKcal / totalKcal) * 100), color: '#FFD166' },
      { name: '脂肪', grams: summary.fatAvg, pct: Math.round((fKcal / totalKcal) * 100), color: '#C792EA' },
    ]

    // 训练热力图：近 10 周
    const heat = []
    let peak = 1
    const raw = []
    for (let i = 69; i >= 0; i--) {
      const key = Fmt.addDays(store.todayKey(), -i)
      const log = store.day(key)
      const volume = (log.workouts || []).reduce((a, w) => a + (w.volume || 0), 0)
      peak = Math.max(peak, volume)
      raw.push({ key, volume, has: (log.workouts || []).length > 0 })
    }
    raw.forEach(item => {
      const level = !item.has ? 0 : (item.volume <= 0 ? 1 : 1 + Math.round((item.volume / peak) * 3))
      heat.push({ key: item.key, level })
    })

    this.setData({
      summary,
      bars,
      target,
      streak: store.streak(),
      macros,
      heat,
      report: buildReport(store, summary),
    })
  },

  copyReport() {
    wx.setClipboardData({ data: this.data.report })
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

function buildReport(store, summary) {
  const s = store.load()
  const lines = ['【FitLog 本周小结】']
  lines.push('记录 ' + summary.loggedDays + ' 天 · 连续记录 ' + store.streak() + ' 天')
  if (summary.loggedDays > 0) {
    lines.push('平均热量 ' + summary.kcalAvg + ' kcal（目标 ' + s.goals.kcal + '）')
    lines.push('平均蛋白 ' + summary.proteinAvg + ' g（目标 ' + s.goals.protein + ' g）')
  }
  lines.push('训练 ' + summary.trainingDays + ' 次 · 总容量 ' + Fmt.thousand(summary.volume) + ' kg')
  const latest = store.latestWeight()
  if (latest) lines.push('体重 ' + latest.value + ' kg · 目标 ' + s.profile.targetWeight + ' kg')
  const a = coach.analyze(store)
  lines.push('状态分 ' + a.score + ' · ' + a.headline)
  return lines.join('\n')
}
