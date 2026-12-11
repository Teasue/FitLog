import Foundation

struct PeriodSummary {
    var span: Int
    var loggedDays: Int
    var kcalAvg: Double
    var pAvg: Double
    var cAvg: Double
    var fAvg: Double
    var trainingDays: Int
    var volume: Double
    var prevVolume: Double
    var waterAvg: Double
    var waterLogDays: Int
    var waterDays: Int
    var weightStart: Double?
    var weightLast: Double?
    var weightDelta: Double?
    var proteinHit: Int
    var kcalHit: Int
    var streak: Int
    var targetWeight: Double?
    var goals: Goals
}

struct Insight: Identifiable {
    enum Tone { case good, warn, info }
    let id = UUID()
    var tone: Tone
    var symbol: String
    var title: String
    var text: String
}

struct Analysis {
    var score: Int
    var headline: String
    var insights: [Insight]
    var tips: [String]
    var summary: PeriodSummary
}

enum Coach {
    @MainActor
    static func summary(_ store: AppStore, span: Int) -> PeriodSummary {
        let keys = (0..<span).map { Fmt.addDays(Fmt.key(), -(span - 1 - $0)) }
        let logs = keys.map { store.day($0) }
        let logged = logs.filter { !$0.meals.isEmpty }
        let goals = store.data.goals

        let kcalAvg = logged.isEmpty ? 0 : logged.reduce(0) { $0 + $1.kcal } / Double(logged.count)
        let pAvg = logged.isEmpty ? 0 : logged.reduce(0) { $0 + $1.protein } / Double(logged.count)
        let cAvg = logged.isEmpty ? 0 : logged.reduce(0) { $0 + $1.carbs } / Double(logged.count)
        let fAvg = logged.isEmpty ? 0 : logged.reduce(0) { $0 + $1.fat } / Double(logged.count)
        let trainingDays = logs.filter { !$0.workouts.isEmpty }.count
        let volume = logs.reduce(0) { $0 + $1.volume }
        let waterDays = logs.filter { Double($0.water) >= Double(goals.water) * 0.9 }.count
        let waterLogged = logs.filter { $0.water > 0 }
        let waterLogDays = waterLogged.count
        let waterAvg = waterLogged.isEmpty
            ? 0
            : Double(waterLogged.reduce(0) { $0 + $1.water }) / Double(waterLogged.count)

        let prevKeys = (0..<span).map { Fmt.addDays(Fmt.key(), -(span * 2 - 1 - $0)) }
        let prevVolume = prevKeys.reduce(0.0) { acc, key in acc + store.day(key).volume }

        let weights = logs.compactMap { $0.weight }.filter { $0 > 0 }
        let weightStart = weights.first
        let weightLast = weights.last
        let proteinHit = logged.filter { $0.protein >= goals.protein * 0.9 }.count
        let kcalHit = logged.filter { abs($0.kcal - goals.kcal) <= goals.kcal * 0.1 }.count

        var delta: Double?
        if let start = weightStart, let last = weightLast {
            delta = ((last - start) * 10).rounded() / 10
        }

        return PeriodSummary(
            span: span,
            loggedDays: logged.count,
            kcalAvg: kcalAvg.rounded(),
            pAvg: pAvg.rounded(),
            cAvg: cAvg.rounded(),
            fAvg: fAvg.rounded(),
            trainingDays: trainingDays,
            volume: volume.rounded(),
            prevVolume: prevVolume.rounded(),
            waterAvg: waterAvg.rounded(),
            waterLogDays: waterLogDays,
            waterDays: waterDays,
            weightStart: weightStart,
            weightLast: weightLast,
            weightDelta: delta,
            proteinHit: proteinHit,
            kcalHit: kcalHit,
            streak: store.streak(),
            targetWeight: store.data.profile.targetWeight,
            goals: goals
        )
    }

    @MainActor
    static func analyze(_ store: AppStore) -> Analysis {
        let s = summary(store, span: 7)
        let g = s.goals
        var insights: [Insight] = []
        var score = 50

        if s.loggedDays == 0 {
            insights.append(
                Insight(
                    tone: .info,
                    symbol: "sparkles",
                    title: "先记录一天，分析才有意义",
                    text: "记下今天吃的东西和一次训练，一周后这里会给出热量、蛋白质和训练趋势的判断。"
                )
            )
            return Analysis(score: 0, headline: "还没有足够数据", insights: insights, tips: [], summary: s)
        }

        let calDev = g.kcal > 0 ? (s.kcalAvg - g.kcal) / g.kcal : 0

        if s.loggedDays >= 3 && abs(calDev) <= 0.1 {
            score += 15
            insights.append(
                Insight(
                    tone: .good,
                    symbol: "target",
                    title: "热量控制很稳",
                    text: "近 \(s.loggedDays) 天平均 \(Fmt.int(s.kcalAvg)) kcal，和目标只差 \(Fmt.int(abs(s.kcalAvg - g.kcal))) kcal。保持这个节奏，体重会按预期变化。"
                )
            )
        } else if calDev > 0.1 {
            score += (abs(calDev) < 0.2 ? 8 : 2)
            insights.append(
                Insight(
                    tone: .warn,
                    symbol: "flame.fill",
                    title: "热量偏高",
                    text: "平均每天超出目标 \(Fmt.int(s.kcalAvg - g.kcal)) kcal，一周累计多出约 \(Fmt.int((s.kcalAvg - g.kcal) * 7)) kcal（约相当于 \(Fmt.int((s.kcalAvg - g.kcal) * 7 / 77)) g 脂肪）。先从减掉一份主食或含糖饮料开始。"
                )
            )
        } else if calDev < -0.1 {
            score += (abs(calDev) < 0.2 ? 8 : 2)
            insights.append(
                Insight(
                    tone: .warn,
                    symbol: "info.circle.fill",
                    title: "吃得太少了",
                    text: "平均比目标少 \(Fmt.int(g.kcal - s.kcalAvg)) kcal。长期过低容易掉肌肉、代谢下降，不建议继续往下压。"
                )
            )
        }

        let pRatio = g.protein > 0 ? s.pAvg / g.protein : 0
        if pRatio >= 0.95 {
            score += 12
            let extra = s.trainingDays >= 2 ? "训练日这个量足够支持肌肉合成。" : "如果开始力量训练，可以再提高 10%。"
            insights.append(
                Insight(
                    tone: .good,
                    symbol: "bolt.fill",
                    title: "蛋白质达标",
                    text: "平均 \(Fmt.int(s.pAvg)) g/天，达到目标的 \(Int((pRatio * 100).rounded()))%。" + extra
                )
            )
        } else {
            score += (pRatio >= 0.8 ? 7 : (pRatio >= 0.6 ? 3 : 0))
            let gap = max(0, g.protein - s.pAvg)
            let chicken = max(1, Int((gap / 25).rounded()))
            let eggs = max(1, Int((gap / 6).rounded()))
            insights.append(
                Insight(
                    tone: pRatio >= 0.8 ? .info : .warn,
                    symbol: "bolt.fill",
                    title: "蛋白质还差一点",
                    text: "平均 \(Fmt.int(s.pAvg)) g，目标 \(Fmt.int(g.protein)) g，还差约 \(Fmt.int(gap)) g。相当于 \(chicken) 份鸡胸肉或 \(eggs) 个鸡蛋。"
                )
            )
        }

        if s.trainingDays >= g.workoutsPerWeek {
            score += 12
            var text = "本周完成 \(s.trainingDays) 次训练，达标。总容量 \(Fmt.int(s.volume)) kg。"
            if s.prevVolume > 0 {
                let change = (s.volume - s.prevVolume) / s.prevVolume * 100
                text += "比上一周期\(change >= 0 ? "提升" : "下降") \(Int(abs(change).rounded()))%。"
            }
            insights.append(Insight(tone: .good, symbol: "trophy.fill", title: "训练频率达成", text: text))
        } else {
            score += (s.trainingDays >= g.workoutsPerWeek - 1 ? 8 : (s.trainingDays > 0 ? 4 : 0))
            let missing = max(0, g.workoutsPerWeek - s.trainingDays)
            let text = s.trainingDays == 0
                ? "这 7 天还没有训练记录。从 20 分钟的推 / 拉 / 腿任意一节开始，比等「有空再练」更有效。"
                : "已经练了 \(s.trainingDays) 次，再安排 \(missing) 次就达标。优先补齐大肌群。"
            insights.append(Insight(tone: .info, symbol: "dumbbell.fill", title: "本周还差 \(missing) 次训练", text: text))
        }

        if s.waterAvg < Double(g.water) * 0.8 {
            let waterText = s.waterLogDays == 0
                ? "这 \(s.span) 天还没有饮水记录。目标是 \(g.water) ml，先从每天两瓶水（约 1L）开始。"
                : "记录的 \(s.waterLogDays) 天里平均 \(Fmt.int(s.waterAvg)) ml，目标是 \(g.water) ml。训练日每多练 1 小时，额外补 500–700 ml。"
            insights.append(
                Insight(tone: .info, symbol: "drop.fill", title: "喝水偏少", text: waterText)
            )
            score += 2
        } else {
            score += 6
        }

        if let delta = s.weightDelta, let last = s.weightLast, let target = s.targetWeight {
            let toGoal = ((last - target) * 10).rounded() / 10
            let losing = target < last
            let goodDirection = losing ? delta <= 0 : delta >= 0
            let text: String
            if abs(toGoal) < 0.5 {
                text = "已经到达目标体重，接下来把重心放在围度与训练表现上。"
            } else if abs(delta) < 0.2 {
                text = "距离目标 \(Fmt.num(target, 1)) kg 还有 \(Fmt.num(abs(toGoal), 1)) kg。这 \(s.span) 天体重基本没变，先把体重记录补全，再看趋势。"
            } else if goodDirection {
                text = "距离目标 \(Fmt.num(target, 1)) kg 还有 \(Fmt.num(abs(toGoal), 1)) kg。方向正确，保持即可。"
            } else {
                text = "距离目标 \(Fmt.num(target, 1)) kg 还有 \(Fmt.num(abs(toGoal), 1)) kg。方向反了，先检查热量记录是否漏记了零食和饮料。"
            }
            insights.append(
                Insight(
                    tone: abs(delta) < 0.2 ? .info : (goodDirection ? .good : .warn),
                    symbol: "scalemass.fill",
                    title: "体重 \(Fmt.num(last, 1)) kg（7 天 \(delta > 0 ? "+" : "")\(Fmt.num(delta, 1)) kg）",
                    text: text
                )
            )
        }

        if s.streak >= 3 { score += 5 }

        if s.proteinHit >= max(3, Int(Double(s.loggedDays) * 0.6)) {
            insights.append(
                Insight(
                    tone: .good,
                    symbol: "checkmark.circle.fill",
                    title: "蛋白质达标 \(s.proteinHit) 天",
                    text: "蛋白质摄入稳定，是这周最值得保持的习惯。"
                )
            )
        }

        let finalScore = min(100, score)
        let headline: String
        if finalScore >= 85 {
            headline = "这周状态很棒"
        } else if finalScore >= 70 {
            headline = "整体在正轨上"
        } else if finalScore >= 55 {
            headline = "有进步空间"
        } else {
            headline = "先从一两件小事改起"
        }

        return Analysis(
            score: finalScore,
            headline: headline,
            insights: Array(insights.prefix(5)),
            tips: tips(s),
            summary: s
        )
    }

    static func tips(_ s: PeriodSummary) -> [String] {
        var result: [String] = []
        let g = s.goals
        if s.pAvg < g.protein * 0.9 {
            let gain = Fmt.int(max(0, (g.protein - s.pAvg) / 3))
            result.append("每餐加 1 份高蛋白（鸡胸 150g / 鸡蛋 2 个 / 希腊酸奶 150g），一天可多 \(gain) g 蛋白。")
        }
        if s.kcalAvg > g.kcal * 1.1 {
            result.append("把含糖饮料换成无糖茶或气泡水，通常一天能省下 150–250 kcal。")
        }
        if s.trainingDays < g.workoutsPerWeek {
            result.append("本周固定 \(g.workoutsPerWeek - s.trainingDays) 个训练时段写进日历，到点直接按模板开练。")
        }
        if s.waterAvg < Double(g.water) * 0.8 {
            result.append("在桌上放一个 1L 水壶，上午、下午各喝完一壶，晚上补剩下的目标量。")
        }
        if s.weightDelta == nil {
            result.append("每天起床后空腹称重并记录，7 天平均值比单日数字更能反映真实变化。")
        }
        if result.isEmpty {
            result.append("维持当前节奏，下周尝试把某个动作的重量或次数提高一点点，渐进超负荷。")
        }
        return Array(result.prefix(3))
    }

    @MainActor
    static func todayFocus(_ store: AppStore) -> [String] {
        let g = store.data.goals
        let log = store.today
        var lines: [String] = []
        let left = store.kcalBudget() - log.kcal
        if log.meals.isEmpty {
            lines.append("今天还没记录饮食")
        } else if left > 0 {
            lines.append("还可以吃 \(Fmt.int(left)) kcal")
        } else {
            lines.append("已超出目标 \(Fmt.int(abs(left))) kcal")
        }
        let proteinLeft = g.protein - log.protein
        if proteinLeft > 0 { lines.append("蛋白还差 \(Fmt.int(proteinLeft)) g") }
        if Double(log.water) < Double(g.water) { lines.append("再喝 \(Fmt.int(Double(g.water) - Double(log.water))) ml 水") }
        if log.workouts.isEmpty { lines.append("还没训练") }
        return lines
    }

    /// 生成一段可直接复制分享的本周小结
    @MainActor
    static func weeklyReport(_ store: AppStore) -> String {
        let s = summary(store, span: 7)
        let a = analyze(store)
        var lines: [String] = []
        lines.append("【FitLog 本周小结】")
        lines.append("记录 \(s.loggedDays) 天 · 连续记录 \(s.streak) 天")
        if s.loggedDays > 0 {
            lines.append("平均热量 \(Fmt.int(s.kcalAvg)) kcal（目标 \(Fmt.int(s.goals.kcal))）")
            lines.append("平均蛋白 \(Fmt.int(s.pAvg)) g（目标 \(Fmt.int(s.goals.protein)) g）")
        }
        var training = "训练 \(s.trainingDays) 次 · 总容量 \(Fmt.int(s.volume)) kg"
        if s.prevVolume > 0 {
            let change = (s.volume - s.prevVolume) / s.prevVolume * 100
            training += "（上期 \(Fmt.int(s.prevVolume)) kg，\(change >= 0 ? "↑" : "↓")\(Int(abs(change).rounded()))%）"
        }
        lines.append(training)
        if let delta = s.weightDelta, let last = s.weightLast {
            lines.append("体重 \(Fmt.num(last, 1)) kg · 7 天 \(delta >= 0 ? "+" : "")\(Fmt.num(delta, 1)) kg")
        }
        if s.waterAvg > 0 {
            lines.append("平均饮水 \(Fmt.int(s.waterAvg)) ml")
        }
        lines.append("状态分 \(a.score) · \(a.headline)")
        return lines.joined(separator: "\n")
    }

    static func autoGoals(profile: Profile) -> Goals {
        let weight = profile.weight
        let height = profile.height
        let age = Double(profile.age)
        let bmr = profile.sex == "female"
            ? 10 * weight + 6.25 * height - 5 * age - 161
            : 10 * weight + 6.25 * height - 5 * age + 5
        let factor = SeedData.activityLevels.first { $0.id == profile.activity }?.factor ?? 1.55
        let tdee = bmr * factor
        let kcal = ((tdee * 0.85) / 10).rounded() * 10
        let protein = (weight * 2).rounded()
        let fat = ((kcal * 0.25) / 9).rounded()
        let carbs = max(0, ((kcal - protein * 4 - fat * 9) / 4).rounded())
        return Goals(
            kcal: kcal,
            protein: protein,
            carbs: carbs,
            fat: fat,
            water: Int((((weight * 35) / 100).rounded()) * 100),
            workoutsPerWeek: 4
        )
    }
}
