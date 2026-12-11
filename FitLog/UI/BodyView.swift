import SwiftUI
import Charts

struct WeightPoint: Identifiable, Hashable {
    var key: String
    var value: Double
    var bodyFat: Double?
    var id: String { key }
}

@MainActor
struct BodyView: View {
    @Environment(AppStore.self) private var store
    @State private var showWeight = false

    private var series: [WeightPoint] {
        store.weightSeries(days: 30).map { WeightPoint(key: $0.key, value: $0.value, bodyFat: $0.bodyFat) }
    }

    private var latest: (key: String, value: Double, bodyFat: Double?)? {
        store.latestWeight()
    }

    private var goals: Goals { store.data.goals }
    private var target: Double { store.data.profile.targetWeight }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    weightCard
                    if fatSeries.count >= 2 { bodyFatCard }
                    waterCard
                    profileCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("身体")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showWeight) { WeightSheet() }
        }
    }

    private var fatSeries: [WeightPoint] {
        series.compactMap { item in
            guard let fat = item.bodyFat, fat > 0 else { return nil }
            return WeightPoint(key: item.key, value: fat, bodyFat: fat)
        }
    }

    // MARK: - 体重

    private var weightCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("体重")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Button {
                        showWeight = true
                    } label: {
                        HStack(spacing: 2) {
                            Image(systemName: "plus").font(.system(size: 11, weight: .bold))
                            Text("记录").font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(Palette.text3)
                    }
                    .buttonStyle(.plain)
                }

                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(latest.map { Fmt.num($0.value, 1) } ?? "—")
                        .font(.system(size: 44, weight: .heavy))
                        .foregroundStyle(Palette.text)
                    Text("kg").font(.system(size: 15, weight: .semibold)).foregroundStyle(Palette.text3)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        if let delta = delta30 {
                            Text("\(delta > 0 ? "+" : "")\(Fmt.num(delta, 1)) kg / 30 天")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(delta > 0 ? Palette.warn : Palette.good)
                        }
                        if let latest {
                            Text("\(Fmt.relDay(latest.key))记录")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Palette.text3)
                        }
                        if let bmi {
                            Text("BMI \(Fmt.num(bmi, 1))")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Palette.text3)
                        }
                    }
                }

                if series.count >= 2 {
                    weightChart
                } else {
                    Text("再记录一次体重，就能看到趋势曲线。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Palette.text3)
                        .padding(.vertical, 12)
                }

                Divider().overlay(Palette.sep)

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("目标").font(.system(size: 11)).foregroundStyle(Palette.text3)
                        Text("\(Fmt.num(target, 1)) kg").font(.system(size: 14.5, weight: .bold)).foregroundStyle(Palette.text)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("距目标").font(.system(size: 11)).foregroundStyle(Palette.text3)
                        Text(remainingText).font(.system(size: 14.5, weight: .bold)).foregroundStyle(Palette.text)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var delta30: Double? {
        guard let first = series.first, let last = series.last, series.count >= 2 else { return nil }
        return ((last.value - first.value) * 10).rounded() / 10
    }

    private var bmi: Double? {
        guard let latest, store.data.profile.height > 0 else { return nil }
        let h = store.data.profile.height / 100
        return latest.value / (h * h)
    }

    private var remainingText: String {
        guard let latest else { return "—" }
        let diff = ((latest.value - target) * 10).rounded() / 10
        return diff > 0 ? "还差 \(Fmt.num(diff, 1)) kg" : "已达成"
    }

    private var weightChart: some View {
        Chart {
            ForEach(series) { point in
                AreaMark(
                    x: .value("日期", Fmt.date(point.key)),
                    y: .value("体重", point.value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Palette.accent.opacity(0.28), Palette.accent.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("日期", Fmt.date(point.key)),
                    y: .value("体重", point.value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Palette.accent)
                .lineStyle(StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))

                PointMark(
                    x: .value("日期", Fmt.date(point.key)),
                    y: .value("体重", point.value)
                )
                .foregroundStyle(Palette.accent)
                .symbolSize(point.key == series.last?.key ? 46 : 14)
            }

            RuleMark(y: .value("目标", target))
                .foregroundStyle(Palette.text3.opacity(0.5))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 5]))
        }
        .chartYScale(domain: yDomain)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisValueLabel {
                    if let day = value.as(Date.self) {
                        Text(Fmt.shortDate(day)).font(.system(size: 9.5)).foregroundStyle(Palette.text3)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(Fmt.num(v, 0)).font(.system(size: 9.5)).foregroundStyle(Palette.text3)
                    }
                }
                AxisGridLine().foregroundStyle(Palette.sep)
            }
        }
        .frame(height: 158)
    }

    private var yDomain: ClosedRange<Double> {
        let values = series.map { $0.value } + [target]
        let lo = values.min() ?? 60
        let hi = values.max() ?? 80
        let pad = max(0.8, (hi - lo) * 0.25)
        return (lo - pad)...(hi + pad)
    }

    // MARK: - 体脂

    private var bodyFatCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("体脂率")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    if let fat = fatSeries.last?.value {
                        TagPill(text: "\(Fmt.num(fat, 1))%", color: Palette.protein, background: Palette.protein.opacity(0.14))
                    }
                }
                Chart(fatSeries) { point in
                    LineMark(
                        x: .value("日期", Fmt.date(point.key)),
                        y: .value("体脂", point.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Palette.protein)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 3)) { value in
                        AxisValueLabel {
                            if let day = value.as(Date.self) {
                                Text(Fmt.shortDate(day)).font(.system(size: 9.5)).foregroundStyle(Palette.text3)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                        AxisValueLabel {
                            if let v = value.as(Double.self) {
                                Text(Fmt.num(v, 0)).font(.system(size: 9.5)).foregroundStyle(Palette.text3)
                            }
                        }
                        AxisGridLine().foregroundStyle(Palette.sep)
                    }
                }
                .frame(height: 120)
            }
        }
    }

    // MARK: - 饮水

    private var waterCard: some View {
        let unit = max(1, goals.water / 8)
        let filled = min(8, Int((Double(store.today.water) / Double(unit)).rounded()))
        let achieved = store.today.water >= goals.water

        return CardBox {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("饮水")
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    TagPill(
                        text: achieved ? "已达标" : "还差 \(Fmt.int(Double(max(0, goals.water - store.today.water)))) ml",
                        color: Palette.water,
                        background: Palette.water.opacity(0.14)
                    )
                }

                HStack(alignment: .center) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(Fmt.int(Double(store.today.water)))
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(Palette.text)
                        Text("/ \(Fmt.int(Double(goals.water))) ml")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.text3)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Button {
                            store.setWater(max(0, store.today.water - 100))
                            Haptics.tap()
                        } label: {
                            Image(systemName: "minus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Palette.water)
                                .frame(width: 32, height: 32)
                                .background(Palette.water.opacity(0.12), in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.setWater(store.today.water + 100)
                            Haptics.tap()
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Palette.water)
                                .frame(width: 32, height: 32)
                                .background(Palette.water.opacity(0.12), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("每次 ±100 ml，也可以点下面的水杯快速跳到对应刻度")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Palette.text3)

                HStack(spacing: 6) {
                    ForEach(0..<8, id: \.self) { index in
                        Button {
                            let target = (index + 1) * unit
                            store.setWater(store.today.water >= target ? index * unit : target)
                            Haptics.tap()
                        } label: {
                            VStack(spacing: 3) {
                                Image(systemName: index < filled ? "drop.fill" : "drop")
                                    .font(.system(size: 16, weight: .regular))
                                Text("\((index + 1) * unit)")
                                    .font(.system(size: 8.5, weight: .semibold))
                            }
                            .foregroundStyle(index < filled ? Palette.water : Palette.text3)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                (index < filled ? Palette.water.opacity(0.14) : Palette.bg),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 身体数据

    private var profileCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 12) {
                Text("身体数据")
                    .font(.system(size: 16.5, weight: .bold))
                    .foregroundStyle(Palette.text)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    infoTile("身高", "\(Fmt.num(store.data.profile.height, 0)) cm")
                    infoTile("年龄", "\(store.data.profile.age) 岁")
                    infoTile("目标体重", "\(Fmt.num(target, 1)) kg")
                    infoTile("每日饮水", "\(Fmt.int(Double(goals.water))) ml")
                }
                Button("记录今天的体重 / 体脂") { showWeight = true }
                    .buttonStyle(SoftButtonStyle())
            }
        }
    }

    private func infoTile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 11)).foregroundStyle(Palette.text3)
            Text(value).font(.system(size: 14.5, weight: .bold)).foregroundStyle(Palette.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Palette.bg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
