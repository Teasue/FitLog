const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

Page({
  data: { weight: '', bodyFat: '', latest: null, goal: 0, bmi: '', diffText: '', water: 0, waterGoal: 0, waterPct: 0 },

  onShow() {
    this.refresh()
    this.drawChart()
  },

  // 近 30 天体重曲线
  drawChart() {
    const s = store.load()
    const points = []
    for (let i = 29; i >= 0; i--) {
      const key = Fmt.addDays(store.todayKey(), -i)
      const d = store.day(key)
      if ((d.weight || 0) > 0) points.push({ key, value: d.weight })
    }
    if (points.length === 0) { this.setData({ hasChart: false }); return }
    this.setData({ hasChart: true })
    const query = wx.createSelectorQuery()
    query.select('#weightChart').fields({ node: true, size: true }).exec(res => {
      if (!res || !res[0] || !res[0].node) return
      const canvas = res[0].node
      const ctx = canvas.getContext('2d')
      const dpr = (wx.getSystemInfoSync().pixelRatio) || 2
      const w = res[0].width
      const h = res[0].height
      canvas.width = w * dpr
      canvas.height = h * dpr
      ctx.scale(dpr, dpr)
      ctx.clearRect(0, 0, w, h)

      const target = s.profile.targetWeight
      const values = points.map(p => p.value).concat([target])
      const min = Math.min.apply(null, values)
      const max = Math.max.apply(null, values)
      const pad = Math.max(0.6, (max - min) * 0.25)
      const lo = min - pad
      const hi = max + pad
      const padL = 34
      const padR = 8
      const padT = 10
      const padB = 22
      const plotW = w - padL - padR
      const plotH = h - padT - padB
      const x = i => points.length === 1 ? padL + plotW / 2 : padL + (plotW * i) / (points.length - 1)
      const y = v => padT + plotH - ((v - lo) / (hi - lo)) * plotH

      // 目标线
      ctx.strokeStyle = 'rgba(255,255,255,0.28)'
      ctx.setLineDash([4, 4])
      ctx.beginPath()
      ctx.moveTo(padL, y(target))
      ctx.lineTo(w - padR, y(target))
      ctx.stroke()
      ctx.setLineDash([])

      // 曲线
      ctx.strokeStyle = '#FF8A3D'
      ctx.lineWidth = 2
      ctx.beginPath()
      points.forEach((p, i) => {
        const px = x(i)
        const py = y(p.value)
        if (i === 0) ctx.moveTo(px, py)
        else ctx.lineTo(px, py)
      })
      ctx.stroke()

      // 端点
      const lastPoint = points[points.length - 1]
      ctx.fillStyle = '#FF8A3D'
      ctx.beginPath()
      ctx.arc(x(points.length - 1), y(lastPoint.value), 3.5, 0, Math.PI * 2)
      ctx.fill()

      // Y 轴标签
      ctx.fillStyle = 'rgba(242,244,248,0.45)'
      ctx.font = '10px sans-serif'
      ctx.textAlign = 'right'
      ctx.fillText(max.toFixed(1), padL - 6, padT + 8)
      ctx.fillText(min.toFixed(1), padL - 6, padT + plotH)

      // X 轴首尾日期
      ctx.textAlign = 'left'
      ctx.fillText(Fmt.shortDate(points[0].key), padL, h - 6)
      ctx.textAlign = 'right'
      ctx.fillText(Fmt.shortDate(lastPoint.key), w - padR, h - 6)
    })
  },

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
