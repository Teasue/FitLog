const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

const SLOT_TITLE = { breakfast: '早餐', lunch: '午餐', dinner: '晚餐', snack: '加餐' }

Page({
  data: {
    slot: 'breakfast', key: '', title: '早餐',
    query: '', foods: [], tab: 'favorite', combos: [],
    selected: null, showPanel: false, grams: '100', preview: null,
    showQuick: false, quick: { name: '', kcal: '', p: '', c: '', f: '' },
  },

  onLoad(options) {
    const slot = options.slot || 'breakfast'
    this.setData({
      slot,
      key: options.key || store.todayKey(),
      title: SLOT_TITLE[slot] || '餐',
    })
    this.filter('')
  },

  filter(query) {
    const s = store.load()
    const q = (query || '').trim()
    let list
    if (q) {
      list = s.foods.filter(f => f.name.indexOf(q) >= 0)
    } else if (this.data.tab === 'favorite') {
      list = (s.favorites || []).map(id => s.foods.find(f => f.id === id)).filter(Boolean)
    } else if (this.data.tab === 'recent') {
      list = (s.recent || []).map(id => s.foods.find(f => f.id === id)).filter(Boolean)
    } else {
      list = s.foods
    }
    list = list.slice(0, 60)
    this.setData({
      query,
      combos: (s.combos || []).map(c => ({ id: c.id, name: c.name, detail: c.items.map(i => i.name).join('、'), kcal: Math.round(c.items.reduce((a, i) => a + (i.kcal || 0), 0)) })),
      foods: list.map(f => ({
      id: f.id, name: f.name, base: f.base || 100,
      kcal: Math.round(f.kcal), p: f.p, c: f.c, f: f.f,
      label: '每 ' + (f.base || 100) + 'g · 蛋白 ' + Fmt.num(f.p, 1) + ' · 碳水 ' + Fmt.num(f.c, 1) + ' · 脂肪 ' + Fmt.num(f.f, 1),
    })) })
  },

  onSearch(e) { this.filter(e.detail.value) },

  switchTab(e) {
    this.setData({ tab: e.currentTarget.dataset.tab })
    this.filter(this.data.query)
  },

  goCustom() { wx.navigateTo({ url: '/pages/customfood/customfood' }) },

  longPressFood(e) {
    const id = e.currentTarget.dataset.id
    const food = store.load().foods.find(f => f.id === id)
    if (!food || !food.isCustom) { wx.showToast({ title: '内置食物不能删除', icon: 'none' }); return }
    wx.showModal({
      title: '删除「' + food.name + '」？',
      content: '只从食物库移除，已记录的饮食不受影响。',
      success: res => {
        if (!res.confirm) return
        store.removeFood(id)
        this.filter(this.data.query)
        wx.showToast({ title: '已删除', icon: 'none' })
      },
    })
  },

  applyCombo(e) {
    const id = e.currentTarget.dataset.id
    const count = store.applyCombo(id, this.data.key, this.data.slot)
    wx.showToast({ title: '已记入 ' + count + ' 样', icon: 'success' })
    setTimeout(() => wx.navigateBack(), 400)
  },

  addFavorite(e) {
    const id = e.currentTarget.dataset.id
    store.toggleFavorite(id)
    this.filter(this.data.query)
  },

  select(e) {
    const id = e.currentTarget.dataset.id
    const food = store.load().foods.find(f => f.id === id)
    if (!food) return
    const grams = (food.grams && food.grams > 0) ? food.grams : (food.base || 100)
    this.setData({ selected: { id: food.id, name: food.name, base: food.base || 100, kcal: food.kcal, p: food.p, c: food.c, f: food.f }, showPanel: true, grams: String(grams) })
    this.updatePreview(String(grams))
  },

  onGrams(e) { this.setData({ grams: e.detail.value }); this.updatePreview(e.detail.value) },

  updatePreview(text) {
    const food = this.data.selected
    if (!food) return
    const grams = parseFloat(text) || 0
    const k = grams / (food.base || 100)
    this.setData({ preview: {
      kcal: Math.round(food.kcal * k),
      p: Fmt.num(food.p * k, 1),
      c: Fmt.num(food.c * k, 1),
      f: Fmt.num(food.f * k, 1),
    } })
  },

  closePanel() { this.setData({ showPanel: false, selected: null }) },
  noop() {},

  confirmAdd() {
    const food = this.data.selected
    const grams = parseFloat(this.data.grams) || 0
    if (!food || grams <= 0) { wx.showToast({ title: '请输入份量', icon: 'none' }); return }
    const k = grams / (food.base || 100)
    store.addMeal({
      slot: this.data.slot,
      name: food.name,
      grams,
      kcal: Math.round(food.kcal * k * 10) / 10,
      p: Math.round(food.p * k * 10) / 10,
      c: Math.round(food.c * k * 10) / 10,
      f: Math.round(food.f * k * 10) / 10,
      foodId: food.id,
    }, this.data.key)
    wx.showToast({ title: '已记录', icon: 'success' })
    setTimeout(() => wx.navigateBack(), 400)
  },

  // 只填营养数据
  openQuick() { this.setData({ showQuick: true, quick: { name: '', kcal: '', p: '', c: '', f: '' } }) },
  closeQuick() { this.setData({ showQuick: false }) },
  onQuickInput(e) {
    const field = e.currentTarget.dataset.field
    const quick = Object.assign({}, this.data.quick)
    quick[field] = e.detail.value
    this.setData({ quick })
  },
  confirmQuick() {
    const q = this.data.quick
    const kcal = parseFloat(q.kcal) || 0
    const p = parseFloat(q.p) || 0
    const c = parseFloat(q.c) || 0
    const f = parseFloat(q.f) || 0
    if (kcal <= 0 && p <= 0 && c <= 0 && f <= 0) { wx.showToast({ title: '至少填一项', icon: 'none' }); return }
    store.addMeal({
      slot: this.data.slot,
      name: (q.name || '').trim() || '快速记录',
      grams: 0, kcal, p, c, f, foodId: null,
    }, this.data.key)
    wx.showToast({ title: '已记录', icon: 'success' })
    setTimeout(() => wx.navigateBack(), 400)
  },
})
