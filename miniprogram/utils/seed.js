// 食物库：每项为「每 100g」的营养值（base 字段可自定义基准重量）
const foods = [
  { name: '鸡胸肉', kcal: 165, p: 31, c: 0, f: 3.6 },
  { name: '白米饭', kcal: 116, p: 2.6, c: 25.9, f: 0.3 },
  { name: '全麦面包', kcal: 247, p: 13, c: 41, f: 3.4 },
  { name: '鸡蛋', kcal: 143, p: 12.6, c: 0.7, f: 9.5 },
  { name: '香蕉', kcal: 89, p: 1.1, c: 22.8, f: 0.3 },
  { name: '牛奶', kcal: 54, p: 3, c: 5, f: 3.2 },
  { name: '燕麦', kcal: 389, p: 16.9, c: 66.3, f: 6.9 },
  { name: '三文鱼', kcal: 208, p: 20.4, c: 0, f: 13.4 },
  { name: '西兰花', kcal: 34, p: 2.8, c: 6.6, f: 0.4 },
  { name: '红薯', kcal: 86, p: 1.6, c: 20.1, f: 0.1 },
  { name: '牛肉', kcal: 250, p: 26, c: 0, f: 15 },
  { name: '酸奶', kcal: 72, p: 3.5, c: 5, f: 3.5 },
  { name: '蛋白粉', kcal: 375, p: 75, c: 10, f: 5 },
  { name: '花生酱', kcal: 588, p: 25, c: 20, f: 50 },
  { name: '土豆', kcal: 77, p: 2, c: 17.5, f: 0.1 },
  { name: '豆腐', kcal: 76, p: 8, c: 1.9, f: 4.8 },
  { name: '苹果', kcal: 52, p: 0.3, c: 13.8, f: 0.2 },
  { name: '虾', kcal: 99, p: 24, c: 0.2, f: 0.3 },
  { name: '意面', kcal: 157, p: 5.8, c: 30.9, f: 0.9 },
  { name: '牛油果', kcal: 160, p: 2, c: 8.5, f: 14.7 },
  { name: '可乐', kcal: 43, p: 0, c: 10.6, f: 0 },
  { name: '啤酒', kcal: 43, p: 0.5, c: 3.6, f: 0 },
  { name: '火锅（混合）', kcal: 180, p: 12, c: 6, f: 12 },
  { name: '拿铁', kcal: 55, p: 3, c: 5, f: 2.5 },
]

const templates = [
  { name: '推日 · 胸肩三头', exercises: [{ name: '杠铃卧推', sets: 4, reps: 8 }, { name: '上斜哑铃推举', sets: 3, reps: 10 }, { name: '侧平举', sets: 3, reps: 15 }] },
  { name: '拉日 · 背二头', exercises: [{ name: '引体向上', sets: 3, reps: 8 }, { name: '杠铃划船', sets: 4, reps: 8 }, { name: '面拉', sets: 3, reps: 15 }] },
  { name: '腿日 · 下肢', exercises: [{ name: '深蹲', sets: 4, reps: 8 }, { name: '罗马尼亚硬拉', sets: 3, reps: 8 }, { name: '腿举', sets: 3, reps: 12 }] },
]

module.exports = { foods, templates }
