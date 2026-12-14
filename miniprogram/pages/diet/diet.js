const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

const SLOTS = [
  { slot: 'breakfast', title: '早餐' },
  { slot: 'lunch', title: '午餐' },
  { slot: 'dinner', title: '晚餐' },
  { slot: 'snack', title: '加餐' },
]

Page({
  data: { key: '', isToday: true, label: '', dateLabel: '', totals: {}, budget: 0, left: 0, slots: [], empty: true },

  onLoad() { this.setData({ key: store.todayKey() }) },
  onShow() { this.refresh() },

  refresh() {
    const key = this.data.key
    const n = store.nutrition(key)
    const budget = store.kcalBudget(key)
    const d = store.day(key)
    const slots = SLOTS.map(s => {
      const items = (d.meals || []).filter(m => m.slot === s.slot)
      return {
        slot: s.slot,
        title: s.title,
        items: items.map(m => ({
          id: m.id,
          name: m.name,
          grams: m.grams || 0,
          kcal: Math.round(m.kcal || 0),
          detail: (m.grams > 0 ? Math.round(m.grams) + 'g · ' : '') + '蛋白 ' + Fmt.num(m.p, 1) + ' · 碳水 ' + Fmt.num(m.c, 1) + ' · 脂肪 ' + Fmt.num(m.f, 1),
        })),
        kcal: Math.round(items.reduce((a, m) => a + (m.kcal || 0), 0)),
      }
    })
    this.setData({
      isToday: key === store.todayKey(),
      label: Fmt.relDay(key),
      dateLabel: Fmt.monthDay(key) + ' · ' + Fmt.weekday(key),
      totals: { kcal: Math.round(n.kcal), p: Math.round(n.p), c: Math.round(n.c), f: Math.round(n.f) },
      budget,
      left: Math.round(budget - n.kcal),
      slots,
      empty: (d.meals || []).length === 0,
    })
  },

  prevDay() {
    this.setData({ key: Fmt.addDays(this.data.key, -1) })
    this.refresh()
  },
  nextDay() {
    const next = Fmt.addDays(this.data.key, 1)
    if (next > store.todayKey()) return
    this.setData({ key: next })
    this.refresh()
  },

  copyPrevious() {
    const from = Fmt.addDays(this.data.key, -1)
    const count = store.copyMeals(from, this.data.key)
    if (count === 0) { wx.showToast({ title: '前一天没有记录', icon: 'none' }); return }
    this.refresh()
    wx.showToast({ title: '已复制 ' + count + ' 条', icon: 'success' })
  },

  // 长按餐段标题 → 存为常用组合
  saveCombo(e) {
    const slot = e.currentTarget.dataset.slot
    const title = e.currentTarget.dataset.title
    const items = (store.day(this.data.key).meals || []).filter(m => m.slot === slot)
    if (!items.length) { wx.showToast({ title: '这一餐还没记录', icon: 'none' }); return }
    wx.showModal({
      title: '存为常用组合',
      editable: true,
      content: title + '·' + items.length + ' 样',
      placeholderText: '组合名称',
      success: res => {
        if (!res.confirm) return
        store.saveCombo((res.content || '').trim() || title, items)
        wx.showToast({ title: '已保存组合', icon: 'success' })
      },
    })
  },

  addFood(e) {
    const slot = e.currentTarget.dataset.slot
    wx.navigateTo({ url: '/pages/foodpicker/foodpicker?slot=' + slot + '&key=' + this.data.key })
  },

  tapItem(e) {
    const id = e.currentTarget.dataset.id
    wx.showActionSheet({
      itemList: ['修改份量', '删除这条'],
      success: res => {
        if (res.tapIndex === 0) this.editGrams(id)
        else this.removeItem(id)
      },
    })
  },

  editGrams(id) {
    const key = this.data.key
    const item = (store.day(key).meals || []).find(m => m.id === id)
    if (!item) return
    wx.showModal({
      title: '修改份量（克）',
      editable: true,
      content: String(item.grams || 0),
      placeholderText: '输入克数',
      success: res => {
        if (!res.confirm) return
        const grams = parseFloat(res.content)
        if (!(grams >= 0)) return
        const ratio = item.grams > 0 ? grams / item.grams : 0
        const d = store.ensureDay(key)
        const target = d.meals.find(m => m.id === id)
        if (!target) return
        target.grams = grams
        target.kcal = Math.round(target.kcal * ratio * 10) / 10
        target.p = Math.round(target.p * ratio * 10) / 10
        target.c = Math.round(target.c * ratio * 10) / 10
        target.f = Math.round(target.f * ratio * 10) / 10
        store.save()
        this.refresh()
      },
    })
  },

  removeItem(id) {
    store.removeMeal(id, this.data.key)
    this.refresh()
    wx.showToast({ title: '已删除', icon: 'none' })
  },
})
