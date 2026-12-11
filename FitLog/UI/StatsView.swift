import SwiftUI
import Charts
import UIKit

struct DayPoint: Identifiable, Hashable {
    var key: String
    var value: Double
    var id: String { key }
}

@MainActor
struct StatsView: View {
    @Environment(AppStore.self) private var store
    @State private var span = 7

    private var summary: PeriodSummary { Coach.summary(store, span: span) }
    private var goals: Goals { store.data.goals }

    private var series: [DayPoint] {
        store.lastNDays(span).map { DayPoint(key: $0, value: store.day($0).kcal) }
    }


    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    picker
                    calorieCard
                    tiles
                    macroCard
                    heatmapCard
                    reportCard
                    checklistCard
                    weightCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("统计")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var picker: some View {
        Picker("周期", selection: $span) {
            Text("近 7 天").tag(7)
            Text("近 30 天").tag(30)
            Text("近 90 天").tag(90)
        }
        .pickerStyle(.segmented)
    }

    private var calorieCard: some View {
        let s = summary
        return CardBox {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("热量趋势")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    TagPill(text: "平均 \(Fmt.int(s.kcalAvg)) kcal")
                }

                Chart {
                    ForEach(series) { point in
                        BarMark(
                            x: .value("日期", Fmt.date(point.key), unit: .day),
                            y: .value("热量", point.value)
                        )
                        .foregroundStyle(point.key == series.last?.key ? Palette.accent : Palette.accent.opacity(0.42))
                        .cornerRadius(5)
                    }
                    RuleMark(y: .value("目标", goals.kcal))
                        .foregroundStyle(Palette.text3.opacity(0.6))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 5]))
                }
                .chartYScale(domain: 0...max(goals.kcal * 1.15, series.map { $0.value }.max() ?? goals.kcal))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: span <= 7 ? 7 : 4)) { value in
                        AxisValueLabel {
                            if let day = value.as(Date.self) {
                                Text(Fmt.shortDate(day)).font(.system(size: 9)).foregroundStyle(Palette.text3)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text(Fmt.int(v)).font(.system(size: 9)).foregroundStyle(Palette.text3)
                            }
                        }
                        AxisGridLine().foregroundStyle(Palette.sep)
                    }
                }
                .frame(height: 168)

                HStack(spacing: 14) {
                    legend(color: Palette.accent, text: "每日摄入")
                    legend(color: Palette.text3.opacity(0.6), text: "目标 \(Fmt.int(goals.kcal))", dashed: true)
                }
            }
        }
    }

    private func legend(color: Color, text: String, dashed: Bool = false) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: dashed ? 12 : 9, height: dashed ? 2 : 9)
            Text(text).font(.system(size: 11)).foregroundStyle(Palette.text3)
        }
    }

    private var tiles: some View {
        let s = summary
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            tile("平均热量", Fmt.int(s.kcalAvg), "kcal", "记录 \(s.loggedDays) 天")
            tile("平均蛋白", Fmt.int(s.pAvg), "g", "\(Int((s.pAvg / max(1, goals.protein) * 100).rounded()))% 目标")
            tile("训练次数", "\(s.trainingDays)", "次", "目标 \(goals.workoutsPerWeek) 次")
            tile("训练容量", Fmt.int(s.volume), "kg", s.prevVolume > 0 ? "上期 \(Fmt.int(s.prevVolume))" : "总吨位")
        }
    }

    // MARK: - 训练打卡热力图

    private var heatDays: [(key: String, volume: Double, hasWorkout: Bool)] {
        (0..<70).map { offset in
            let key = Fmt.addDays(Fmt.key(), -(69 - offset))
            let log = store.day(key)
            return (key, log.volume, !log.workouts.isEmpty)
        }
    }

    private var heatmapCard: some View {
        let days = heatDays
        let peak = max(days.map(\.volume).max() ?? 0, 1)
        return CardBox {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("训练打卡")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    TagPill(text: "近 10 周")
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                    ForEach(days, id: \.key) { day in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(color(for: day, peak: peak))
                            .frame(height: 16)
                    }
                }
                HStack(spacing: 6) {
                    Text("少").font(.system(size: 10)).foregroundStyle(Palette.text3)
                    ForEach(0..<4, id: \.self) { step in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Palette.accent.opacity(0.15 + 0.25 * Double(step)))
                            .frame(width: 12, height: 10)
                    }
                    Text("多").font(.system(size: 10)).foregroundStyle(Palette.text3)
                    Spacer()
                    Text("颜色越深 = 当天训练容量越大")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.text3)
                }
            }
        }
    }

    private func color(for day: (key: String, volume: Double, hasWorkout: Bool), peak: Double) -> Color {
        guard day.hasWorkout else { return Palette.sep.opacity(0.5) }
        if day.volume <= 0 { return Palette.accent.opacity(0.28) }   // 只记了时长/消耗的训练
        return Palette.accent.opacity(0.3 + 0.7 * min(1, day.volume / peak))
    }

    // MARK: - 本周小结

    private var reportCard: some View {
        let text = Coach.weeklyReport(store)
        return CardBox {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("本周小结")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Button {
                        UIPasteboard.general.string = text
                        store.notify("已复制到剪贴板", kind: .success)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "doc.on.doc").font(.system(size: 11, weight: .semibold))
                            Text("复制").font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(Palette.accent)
                    }
                    .buttonStyle(.plain)
                }
                Text(text)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Palette.text2)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func tile(_ title: String, _ value: String, _ unit: String, _ foot: String) -> some View {
        CardBox(padding: 13) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Palette.text3)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(.system(size: 25, weight: .heavy))
                        .foregroundStyle(Palette.text)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    Text(unit).font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.text3)
                }
                Text(foot).font(.system(size: 10.5)).foregroundStyle(Palette.text3)
            }
        }
    }

    private var macroCard: some View {
        let s = summary
        return CardBox {
            VStack(alignment: .leading, spacing: 12) {
                Text("宏量营养结构")
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(Palette.text)

                macroRow("蛋白质", s.pAvg, goals.protein, Palette.protein)
                macroRow("碳水", s.cAvg, goals.carbs, Palette.carb)
                macroRow("脂肪", s.fAvg, goals.fat, Palette.fat)

                Text("按近 \(span) 天中有记录的 \(s.loggedDays) 天计算平均值。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Palette.text3)
            }
        }
    }

    private func macroRow(_ title: String, _ value: Double, _ goal: Double, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.text2)
                .frame(width: 44, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.ringTrack)
                    Capsule()
                        .fill(color)
                        .frame(width: geo.size.width * min(1, value / max(1, goal)))
                }
            }
            .frame(height: 8)
            HStack(spacing: 0) {
                Text(Fmt.int(value)).font(.system(size: 13, weight: .bold))
                Text("/\(Fmt.int(goal))g").font(.system(size: 10)).foregroundStyle(Palette.text3)
            }
            .foregroundStyle(Palette.text)
            .frame(width: 74, alignment: .trailing)
        }
    }

    private var checklistCard: some View {
        let s = summary
        return CardBox {
            VStack(alignment: .leading, spacing: 0) {
                Text("达标情况")
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .padding(.bottom, 8)

                checkRow("bolt.fill", "蛋白质达标", "\(s.proteinHit) 天")
                checkRow("flame.fill", "热量在目标 ±10%", "\(s.kcalHit) 天")
                checkRow("drop.fill", "饮水达标", "\(s.waterDays) 天")
                checkRow("dumbbell.fill", "完成训练", "\(s.trainingDays) 天")
                checkRow("calendar", "有记录", "\(s.loggedDays) / \(span) 天", last: true)
            }
        }
    }

    private func checkRow(_ symbol: String, _ title: String, _ value: String, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.text3)
                    .frame(width: 16)
                Text(title).font(.system(size: 13.5)).foregroundStyle(Palette.text2)
                Spacer()
                Text(value).font(.system(size: 14, weight: .bold)).foregroundStyle(Palette.text)
            }
            .padding(.vertical, 10)
            if !last { Divider().overlay(Palette.sep) }
        }
    }

    private var weightCard: some View {
        let s = summary
        return CardBox {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("体重变化")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    if let last = s.weightLast {
                        TagPill(text: "\(Fmt.num(last, 1)) kg")
                    }
                }
                if let delta = s.weightDelta {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(delta > 0 ? "+" : "")\(Fmt.num(delta, 1))")
                            .font(.system(size: 34, weight: .heavy))
                            .foregroundStyle(delta > 0 ? Palette.warn : Palette.good)
                        Text("kg")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(delta > 0 ? Palette.warn : Palette.good)
                        Text("近 \(span) 天").font(.system(size: 11.5)).foregroundStyle(Palette.text3)
                    }
                    Text("目标体重 \(Fmt.num(store.data.profile.targetWeight, 1)) kg。体重按天波动 1–2 kg 属正常，关注 7 天平均趋势。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Palette.text3)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("这个周期内体重记录不足，去「身体」页记录一下吧。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Palette.text3)
                }
            }
        }
    }
}
