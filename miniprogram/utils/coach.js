// 本地规则引擎（与 iOS 版同一套判断逻辑，离线运行）
const Fmt = require('./fmt')

function analyze(store) {
  const s = store.load()
  const goals = s.goals
  const summary = store.periodSummary(7)
  const insights = []
  let score = 50

  if (summary.loggedDays === 0) {
    return {
      score: 0,
      headline: '还没有足够数据',
      insights: [{ tone: 'info', title: '先记录一天', text: '记下今天吃的东西和一次训练，一周后这里会给出热量、蛋白质和训练趋势的判断。' }],
      summary,
    }
  }

  // 热量
  const calDev = goals.kcal > 0 ? (summary.kcalAvg - goals.kcal) / goals.kcal : 0
  if (summary.loggedDays >= 3 && Math.abs(calDev) <= 0.1) {
    score += 15
    insights.push({ tone: 'good', title: '热量控制很稳', text: '近 ' + summary.loggedDays + ' 天平均 ' + Fmt.thousand(summary.kcalAvg) + ' kcal，和目标相差 ' + Fmt.thousand(Math.abs(summary.kcalAvg - goals.kcal)) + ' kcal。' })
  } else if (calDev > 0.1) {
    score += Math.abs(calDev) < 0.2 ? 8 : 2
    insights.push({ tone: 'warn', title: '热量偏高', text: '平均每天超出目标 ' + Fmt.thousand(summary.kcalAvg - goals.kcal) + ' kcal，先从减掉一份主食或含糖饮料开始。' })
  } else if (calDev < -0.1) {
    score += Math.abs(calDev) < 0.2 ? 8 : 2
    insights.push({ tone: 'warn', title: '吃得太少了', text: '平均比目标少 ' + Fmt.thousand(goals.kcal - summary.kcalAvg) + ' kcal。长期过低容易掉肌肉、代谢下降。' })
  }

  // 蛋白
  const pRatio = goals.protein > 0 ? summary.proteinAvg / goals.protein : 0
  if (pRatio >= 0.95) {
    score += 12
    insights.push({ tone: 'good', title: '蛋白质达标', text: '平均 ' + summary.proteinAvg + ' g/天，达到目标的 ' + Math.round(pRatio * 100) + '%。' })
  } else {
    score += pRatio >= 0.8 ? 7 : (pRatio >= 0.6 ? 3 : 0)
    const gap = Math.max(0, Math.round(goals.protein - summary.proteinAvg))
    insights.push({ tone: pRatio >= 0.8 ? 'info' : 'warn', title: '蛋白质还差一点', text: '平均 ' + summary.proteinAvg + ' g，目标 ' + goals.protein + ' g，还差约 ' + gap + ' g（约 ' + Math.max(1, Math.round(gap / 25)) + ' 份鸡胸肉）。' })
  }

  // 训练
  if (summary.trainingDays >= goals.workoutsPerWeek) {
    score += 12
    insights.push({ tone: 'good', title: '训练频率达成', text: '本周完成 ' + summary.trainingDays + ' 次训练。' })
  } else {
    score += summary.trainingDays > 0 ? 4 : 0
    insights.push({ tone: 'info', title: '本周还差 ' + Math.max(0, goals.workoutsPerWeek - summary.trainingDays) + ' 次训练', text: summary.trainingDays === 0 ? '这 7 天还没有训练记录。' : '已经练了 ' + summary.trainingDays + ' 次，再安排 ' + (goals.workoutsPerWeek - summary.trainingDays) + ' 次就达标。' })
  }

  // 饮水
  const waterAvg = averageWater(store, 7)
  if (waterAvg < goals.water * 0.8) {
    insights.push({ tone: 'info', title: '喝水偏少', text: '近 7 天平均 ' + Fmt.thousand(waterAvg) + ' ml，目标是 ' + Fmt.thousand(goals.water) + ' ml。' })
    score += 2
  } else {
    score += 6
  }

  // 体重
  const latest = store.latestWeight()
  if (latest) {
    const target = s.profile.targetWeight
    const toGoal = Math.round((latest.value - target) * 10) / 10
    if (Math.abs(toGoal) < 0.5) {
      insights.push({ tone: 'good', title: '体重 ' + latest.value + ' kg', text: '已经到达目标体重，接下来把重心放在围度与训练表现上。' })
    } else {
      const gaining = target > latest.value
      insights.push({ tone: 'info', title: '体重 ' + latest.value + ' kg', text: gaining ? '距离目标 ' + target + ' kg 还需增加 ' + Math.abs(toGoal) + ' kg。' : '距离目标 ' + target + ' kg 还有 ' + Math.abs(toGoal) + ' kg。' })
    }
  }

  if (summary.streak >= 3) score += 5

  const finalScore = Math.min(100, score)
  let headline = '先从一两件小事改起'
  if (finalScore >= 85) headline = '这周状态很棒'
  else if (finalScore >= 70) headline = '整体在正轨上'
  else if (finalScore >= 55) headline = '有进步空间'

  return { score: finalScore, headline, insights: insights.slice(0, 4), summary }
}

function averageWater(store, span) {
  let total = 0
  let days = 0
  for (let i = 0; i < span; i++) {
    const d = store.day(Fmt.addDays(store.todayKey(), -i))
    if ((d.water || 0) > 0) { total += d.water; days++ }
  }
  return days ? Math.round(total / days) : 0
}

function todayFocus(store) {
  const s = store.load()
  const goals = s.goals
  const d = store.day(store.todayKey())
  const lines = []
  const left = store.kcalBudget() - store.nutrition(store.todayKey()).kcal
  if (!d.meals || d.meals.length === 0) lines.push('今天还没记录饮食')
  else if (left > 0) lines.push('还可以吃 ' + Fmt.thousand(left) + ' kcal')
  else lines.push('已超出目标 ' + Fmt.thousand(Math.abs(left)) + ' kcal')

  const protein = store.nutrition(store.todayKey()).p
  if (protein < goals.protein) lines.push('蛋白还差 ' + Math.round(goals.protein - protein) + 'g')
  const waterLeft = goals.water - (d.water || 0)
  if (waterLeft > 0) lines.push('再喝 ' + Fmt.thousand(waterLeft) + 'ml 水')
  if (!d.workouts || d.workouts.length === 0) lines.push('还没训练')
  return lines
}

module.exports = { analyze, todayFocus, averageWater }
