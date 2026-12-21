const store = require('../../utils/store')
const Fmt = require('../../utils/fmt')

const SLOT_TITLE = { breakfast: '早餐', lunch: '午餐', dinner: '晚餐', snack: '加餐' }

Page({
  data: {
    slot: 'breakfast', key: '', title: '早餐',
    query: '', foods: [], tab: 'favorite', combos: [],
    selected: null, showPanel: false, grams: '100', preview: null,
    showQuick: false, quick: { name: '', kcal: '', p: '', c: '', f: '' },
    keyboardHeight: 0, panelMaxHeight: 0,
    quickFocusId: '', quickScrollHeight: 0,
  },

  onLoad(options) {
    const slot = options.slot || 'breakfast'
    const info = typeof wx.getWindowInfo === 'function' ? wx.getWindowInfo() : wx.getSystemInfoSync()
    this._windowHeight = (info && info.windowHeight) || 667
    this._keyboardListener = res => this.handleKeyboardHeight(res)
    this.setData({
      slot,
      key: options.key || store.todayKey(),
      title: SLOT_TITLE[slot] || '餐',
      panelMaxHeight: this.panelHeightFor(0),
    })
    this.filter('')
  },

  onShow() {
    if (this._keyboardListener && wx.onKeyboardHeightChange) wx.onKeyboardHeightChange(this._keyboardListener)
    if (this.data.showQuick) this.applyQuickScrollHeight()
  },

  onHide() {
    if (this._keyboardListener && wx.offKeyboardHeightChange) wx.offKeyboardHeightChange(this._keyboardListener)
    this._quickFocusField = ''
    if (this.data.keyboardHeight || this.data.quickFocusId) {
      this.setData({ keyboardHeight: 0, panelMaxHeight: this.panelHeightFor(0), quickFocusId: '' })
    }
  },

  onUnload() {
    if (this._keyboardListener && wx.offKeyboardHeightChange) wx.offKeyboardHeightChange(this._keyboardListener)
  },

  // 底部弹层是 fixed 的：微信默认只会把页面往上推，弹层仍会被键盘盖住。
  // 这里监听真实键盘高度，自己把弹层顶到键盘上方，并把面板高度限制在可见区域内。
  panelHeightFor(keyboardHeight) {
    return Math.max(120, Math.round((this._windowHeight || 667) - keyboardHeight - 16))
  },

  handleKeyboardHeight(res) {
    const keyboardHeight = Math.max(0, (res && res.height) || 0)
    if (keyboardHeight === this.data.keyboardHeight) return
    this.setData({ keyboardHeight, panelMaxHeight: this.panelHeightFor(keyboardHeight) }, () => {
      this.applyQuickScrollHeight()
      if (keyboardHeight > 0) this.revealQuickField()
    })
  },

  // 兜底：部分机型 / 基础库不触发 wx.onKeyboardHeightChange，输入框自身的键盘高度事件同样能拿到
  onKeyboardHeightEvent(e) { this.handleKeyboardHeight(e.detail || {}) },

  // 兜底：聚焦事件的 detail.height 也是当前键盘高度（基础库 1.9.90+）
  onGramsFocus(e) {
    const height = e.detail && e.detail.height
    if (height > 0) this.handleKeyboardHeight({ height })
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

  goCustom() { wx.hideKeyboard(); wx.navigateTo({ url: '/pages/customfood/customfood' }) },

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
    wx.hideKeyboard()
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

  closePanel() {
    this._quickFocusField = ''
    wx.hideKeyboard()
    this.setData({ showPanel: false, selected: null, quickFocusId: '' })
  },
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
    wx.hideKeyboard()
    wx.showToast({ title: '已记录', icon: 'success' })
    setTimeout(() => wx.navigateBack(), 400)
  },

  // 只填营养数据
  openQuick() {
    this._quickFocusField = ''
    this._quickChrome = 0
    this._quickInnerHeight = 0
    this.setData({
      showQuick: true, quick: { name: '', kcal: '', p: '', c: '', f: '' },
      quickFocusId: '', quickScrollHeight: 0,
    }, () => this.measureQuick())
  },

  closeQuick() {
    this._quickFocusField = ''
    wx.hideKeyboard()
    this.setData({ showQuick: false, quickFocusId: '', quickScrollHeight: 0 })
  },

  onQuickFocus(e) {
    this._quickFocusField = e.currentTarget.dataset.field
    const height = e.detail && e.detail.height
    if (height > 0) this.handleKeyboardHeight({ height })
    this.revealQuickField()
  },
  onQuickBlur() { this._quickFocusField = '' },

  // 量出标题/内边距占的高度和表单本身的高度，键盘挡住时把表单放进可滚动区域
  measureQuick() {
    const query = wx.createSelectorQuery()
    query.select('#quickPanel').boundingClientRect()
    query.select('#quickScroll').boundingClientRect()
    query.select('#quickInner').boundingClientRect()
    query.exec(res => {
      if (!this.data.showQuick || !res || !res[0] || !res[2]) return
      this._quickChrome = Math.max(0, res[0].height - (res[1] ? res[1].height : 0))
      this._quickInnerHeight = res[2].height
      this.applyQuickScrollHeight()
    })
  },

  applyQuickScrollHeight() {
    if (!this.data.showQuick || !this._quickInnerHeight) return
    const available = Math.max(120, this.data.panelMaxHeight - (this._quickChrome || 0))
    const height = Math.round(Math.min(this._quickInnerHeight, available))
    if (height === this.data.quickScrollHeight) return
    this.setData({ quickScrollHeight: height }, () => {
      if (this._quickFocusField) this.revealQuickField()
    })
  },

  // 键盘弹出后聚焦的输入框可能滚到可视区外，重新指定 scroll-into-view 把它滚回来
  revealQuickField() {
    if (!this.data.showQuick || !this._quickFocusField) return
    const id = 'quick-' + this._quickFocusField
    this.setData({ quickFocusId: '' }, () => {
      if (this.data.showQuick && this._quickFocusField) this.setData({ quickFocusId: id })
    })
  },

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
    wx.hideKeyboard()
    wx.showToast({ title: '已记录', icon: 'success' })
    setTimeout(() => wx.navigateBack(), 400)
  },
})
