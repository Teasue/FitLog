import SwiftUI

@MainActor
struct TodayView: View {
    @Environment(AppStore.self) private var store
    @State private var showSettings = false
    @State private var showCoach = false
    @State private var showWeight = false
    @State private var addSlot: MealSlot?

    private var goals: Goals { store.data.goals }
    private var today: DayLog { store.today }
    /// 当日可吃额度（含训练回填）
    private var budget: Double { store.kcalBudget() }
    private var credited: Double { store.creditedKcal() }
    private var left: Double { budget - today.kcal }

    private var greeting: String {
        let hour = Fmt.calendar.component(.hour, from: Date())
        switch hour {
        case ..<6: return "夜深了"
        case 6..<11: return "早上好"
        case 11..<14: return "中午好"
        case 14..<18: return "下午好"
        default: return "晚上好"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    hero
                    quickActions
                    aiCard
                    mealsCard
                    workoutsCard
                    miniRow
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("今日")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(Palette.text2)
                    }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showCoach) { CoachSheet() }
            .sheet(isPresented: $showWeight) { WeightSheet() }
            .sheet(item: $addSlot) { slot in
                FoodPickerSheet(key: store.todayKey, slot: slot) {
                    addSlot = nil
                }
            }
        }
    }

    // MARK: - 顶部能量卡

    private var hero: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(greeting)\(store.data.profile.name.isEmpty ? "" : "，\(store.data.profile.name)")")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.62))
                    Text("今天的目标")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if store.streak() > 0 {
                    HStack(spacing: 5) {
                        Image(systemName: "flame.fill").font(.system(size: 11))
                        Text("连续 \(store.streak()) 天").font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.88))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.1), in: Capsule())
                    .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 1))
                }
            }

            HStack(spacing: 18) {
                RingView(
                    progress: budget > 0 ? today.kcal / budget : 0,
                    size: 136,
                    lineWidth: 11,
                    color: left < 0 ? Palette.danger : Palette.accent,
                    track: .white.opacity(0.14)
                ) {
                    VStack(spacing: 1) {
                        Text(left >= 0 ? Fmt.int(left) : "+\(Fmt.int(abs(left)))")
                            .font(.system(size: 30, weight: .heavy))
                            .foregroundStyle(.white)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                        Text(left >= 0 ? "kcal 剩余" : "kcal 超出")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    .frame(width: 104)
                }

                VStack(spacing: 9) {
                    HStack(spacing: 2) {
                        Text(Fmt.int(today.kcal))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                        Text("/ \(Fmt.int(budget)) kcal 已摄入")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if credited > 0 {
                        Text("基础 \(Fmt.int(goals.kcal)) ＋ 训练回填 \(Fmt.int(credited))")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    MacroBar(label: "蛋白质", value: today.protein, goal: goals.protein, color: Palette.protein, onDark: true)
                    MacroBar(label: "碳水", value: today.carbs, goal: goals.carbs, color: Palette.carb, onDark: true)
                    MacroBar(label: "脂肪", value: today.fat, goal: goals.fat, color: Palette.fat, onDark: true)
                }
            }
        }
        .padding(18)
        .background {
            ZStack {
                LinearGradient(colors: [Palette.heroTop, Palette.heroBottom], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(
                    colors: [Palette.accent.opacity(0.55), Color.clear],
                    center: .init(x: 0.92, y: 0.05),
                    startRadius: 4,
                    endRadius: 210
                )
                .blendMode(.screen)
                .opacity(0.85)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(.white.opacity(0.07), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.28), radius: 22, y: 14)
    }

    // MARK: - 快捷记录

    private var quickActions: some View {
        HStack(spacing: 10) {
            quickButton(title: "记饮食", symbol: "fork.knife", color: Color(hex: "#FF7A45")) {
                addSlot = .breakfast
            }
            quickButton(title: "开始训练", symbol: "play.fill", color: Color(hex: "#FF5C7A")) {
                startQuickWorkout()
            }
            quickButton(title: "喝水 +100", symbol: "drop.fill", color: Palette.water) {
                store.setWater(today.water + 100)
                Haptics.tap()
                store.notify("+100 ml", kind: .success)
            }
            quickButton(title: "称体重", symbol: "scalemass.fill", color: Color(hex: "#A78BFA")) {
                showWeight = true
            }
        }
    }

    private func quickButton(title: String, symbol: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: 38, height: 38)
                    .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.text2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.sep, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 教练卡

    private var aiCard: some View {
        let analysis = Coach.analyze(store)
        let focus = Coach.todayFocus(store)
        return Button {
            showCoach = true
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: "sparkles").font(.system(size: 13, weight: .semibold))
                        Text("教练分析").font(.system(size: 12.5, weight: .bold))
                    }
                    .foregroundStyle(Palette.accent)
                    Spacer()
                    if analysis.summary.loggedDays > 0 {
                        HStack(spacing: 1) {
                            Text("\(analysis.score)").font(.system(size: 20, weight: .heavy))
                            Text("分").font(.system(size: 11, weight: .semibold)).opacity(0.7)
                        }
                        .foregroundStyle(Palette.accent)
                    } else {
                        TagPill(text: "等待数据", color: Palette.text3, background: Palette.bg)
                    }
                }
                Text(analysis.summary.loggedDays > 0
                     ? focus.joined(separator: " · ")
                     : "记录第一餐和第一次训练，这里会给出热量、蛋白质、训练量和体重趋势的每周分析。")
                    .font(.system(size: 13.5))
                    .foregroundStyle(Palette.text2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 2) {
                    Text(analysis.summary.loggedDays > 0 ? "查看本周分析" : "看看能分析什么")
                        .font(.system(size: 13, weight: .semibold))
                    Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(Palette.text)
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack(alignment: .topTrailing) {
                    Palette.card
                    LinearGradient(
                        colors: [Palette.accent.opacity(0.1), .clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Palette.accent.opacity(0.22), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 今日饮食

    private var mealsCard: some View {
        CardBox {
            VStack(spacing: 0) {
                SectionHeader(title: "今日饮食", trailing: "全部")

                VStack(spacing: 0) {
                    ForEach(MealSlot.allCases) { slot in
                        let items = today.meals.filter { $0.slot == slot }
                        let kcal = items.reduce(0) { $0 + $1.kcal }
                        Button {
                            addSlot = slot
                        } label: {
                            HStack(spacing: 11) {
                                Image(systemName: slot.symbol)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Palette.text2)
                                    .frame(width: 34, height: 34)
                                    .background(Palette.bg, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(slot.title)
                                        .font(.system(size: 14.5, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text(items.isEmpty ? "点击添加食物" : items.map { $0.name }.joined(separator: "、"))
                                        .font(.system(size: 12))
                                        .foregroundStyle(Palette.text3)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                if kcal > 0 {
                                    HStack(spacing: 2) {
                                        Text(Fmt.int(kcal)).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(Palette.text)
                                        Text("kcal").font(.system(size: 11)).foregroundStyle(Palette.text3)
                                    }
                                }
                                Image(systemName: "plus")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Palette.text2)
                                    .frame(width: 26, height: 26)
                                    .background(Palette.bg, in: Circle())
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if slot != .snack {
                            Divider().overlay(Palette.sep)
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    // MARK: - 今日训练

    private var workoutsCard: some View {
        CardBox {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "今日训练", trailing: today.workouts.isEmpty ? nil : "训练库")
                if today.workouts.isEmpty {
                    HStack {
                        Text("还没有训练记录，今天练一节？")
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.text3)
                        Spacer()
                        Button("开始训练") { startQuickWorkout() }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .frame(height: 34)
                            .background(Palette.accent, in: Capsule())
                    }
                } else {
                    ForEach(today.workouts) { workout in
                        HStack(spacing: 11) {
                            Image(systemName: "dumbbell.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.accent)
                                .frame(width: 34, height: 34)
                                .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(workout.name)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text("\(Fmt.timeHM(workout.start)) · \(Fmt.duration(workout.duration)) · \(workout.doneCount) 组")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Palette.text3)
                            }
                            Spacer()
                            HStack(spacing: 1) {
                                Text(Fmt.int(workout.volume)).font(.system(size: 15, weight: .bold))
                                Text("kg").font(.system(size: 10.5)).foregroundStyle(Palette.text3)
                            }
                            .foregroundStyle(Palette.text)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 饮水 / 体重

    private var miniRow: some View {
        HStack(spacing: 12) {
            CardBox(padding: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        Image(systemName: "drop.fill").font(.system(size: 11)).foregroundStyle(Palette.water)
                        Text("饮水").font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Palette.text2)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(Fmt.int(Double(today.water))).font(.system(size: 19, weight: .bold)).foregroundStyle(Palette.text)
                        Text("/ \(Fmt.int(Double(goals.water))) ml").font(.system(size: 11)).foregroundStyle(Palette.text3)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Palette.ringTrack)
                            Capsule()
                                .fill(Palette.water)
                                .frame(width: geo.size.width * min(1, Double(today.water) / Double(max(1, goals.water))))
                        }
                    }
                    .frame(height: 4)
                }
            }

            CardBox(padding: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        Image(systemName: "scalemass.fill").font(.system(size: 11)).foregroundStyle(Color(hex: "#A78BFA"))
                        Text("体重").font(.system(size: 11.5, weight: .semibold)).foregroundStyle(Palette.text2)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(store.latestWeight().map { Fmt.num($0.value, 1) } ?? "—")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(Palette.text)
                        Text("kg").font(.system(size: 11)).foregroundStyle(Palette.text3)
                    }
                    Text(weightFootnote)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Palette.text3)
                        .lineLimit(1)
                }
            }
        }
    }

    private var weightFootnote: String {
        guard let latest = store.latestWeight() else { return "记录后查看趋势" }
        let target = store.data.profile.targetWeight
        let diff = latest.value - target
        return diff > 0 ? "距目标 \(Fmt.num(diff, 1)) kg" : "已达成目标"
    }

    private func startQuickWorkout() {
        if let template = store.data.templates.first {
            store.startSession(template: template)
        } else {
            store.startFreeSession()
        }
        Haptics.rigid()
    }
}
