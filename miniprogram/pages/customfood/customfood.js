const store = require('../../utils/store')

Page({
  data: { name: '', base: '100', kcal: '', p: '', c: '', f: '' },

  onInput(e) {
    const field = e.currentTarget.dataset.field
    this.setData({ [field]: e.detail.value })
  },

  save() {
    const name = (this.data.name || '').trim()
    const kcal = parseFloat(this.data.kcal) || 0
    const base = parseFloat(this.data.base) || 100
    if (!name) { wx.showToast({ title: '填食物名称', icon: 'none' }); return }
    if (kcal <= 0) { wx.showToast({ title: '填热量', icon: 'none' }); return }
    store.addFood({
      id: store.uid(),
      name,
      kcal,
      p: parseFloat(this.data.p) || 0,
      c: parseFloat(this.data.c) || 0,
      f: parseFloat(this.data.f) || 0,
      base: base > 0 ? base : 100,
      isCustom: true,
    })
    wx.showToast({ title: '已加入食物库', icon: 'success' })
    setTimeout(() => wx.navigateBack(), 400)
  },
})
