import SwiftUI

struct FoodPickerTarget: Identifiable {
    let id = UUID()
    var slot: MealSlot
    var editing: MealItem?
}

@MainActor
struct DietView: View {
    @Environment(AppStore.self) private var store
    @State private var dayKey = Fmt.key()
    @State private var comboSource: (slot: MealSlot, items: [MealItem])?
    @State private var comboName = ""
    @State private var showComboName = false
    @State private var target: FoodPickerTarget?

    private var goals: Goals { store.data.goals }
    private var log: DayLog { store.day(dayKey) }
    private var isToday: Bool { dayKey == Fmt.key() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    dateBar
                    summaryCard
                    if log.meals.isEmpty, !store.day(Fmt.addDays(dayKey, -1)).meals.isEmpty {
                        copyButton
                    }
                    mealsSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("饮食")
            .navigationBarTitleDisplayMode(.large)
            .alert("存为常用组合", isPresented: $showComboName) {
                TextField("组合名称", text: $comboName)
                Button("保存") {
                    if let source = comboSource {
                        store.saveCombo(name: comboName.isEmpty ? "组合" : comboName, from: source.items)
                        store.notify("已存为常用组合", kind: .success)
                    }
                    comboSource = nil
                }
                Button("取消", role: .cancel) { comboSource = nil }
            } message: {
                Text("下次在「记饮食」里点这个组合，整餐一键记录。")
            }
            .sheet(item: $target) { item in
                FoodPickerSheet(key: dayKey, slot: item.slot, editing: item.editing) {
                    target = nil
                }
            }
        }
    }

    private var dateBar: some View {
        HStack {
            Button {
                dayKey = Fmt.addDays(dayKey, -1)
                Haptics.tap()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text2)
                    .frame(width: 34, height: 34)
                    .background(Palette.card, in: Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            VStack(spacing: 1) {
                Text(isToday ? "今天" : Fmt.relDay(dayKey))
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundStyle(Palette.text)
                Text("\(Fmt.monthDay(dayKey)) · \(Fmt.weekday(dayKey))\(isToday ? "" : " · 补记")")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.text3)
            }

            Spacer()

            Button {
                if dayKey != Fmt.key() {
                    dayKey = Fmt.addDays(dayKey, 1)
                    Haptics.tap()
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(dayKey == Fmt.key() ? Palette.text3.opacity(0.4) : Palette.text2)
                    .frame(width: 34, height: 34)
                    .background(Palette.card, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(dayKey == Fmt.key())
        }
        .padding(.horizontal, 2)
    }

    private var summaryCard: some View {
        let budget = store.kcalBudget(key: dayKey)
        let credit = store.creditedKcal(key: dayKey)
        let left = budget - log.kcal
        return CardBox {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(isToday ? "今日摄入" : "当日摄入")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text3)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(Fmt.int(log.kcal))
                                .font(.system(size: 34, weight: .heavy))
                                .foregroundStyle(Palette.text)
                            Text("kcal").font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.text3)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(left >= 0 ? "还可摄入 \(Fmt.int(left)) kcal" : "超出 \(Fmt.int(abs(left))) kcal")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(left >= 0 ? Palette.good : Palette.danger)
                        Text(credit > 0
                             ? "目标 \(Fmt.int(goals.kcal)) ＋ 训练 \(Fmt.int(credit))"
                             : "目标 \(Fmt.int(goals.kcal)) kcal")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Palette.text3)
                    }
                }

                MacroStackBar(protein: log.protein, carbs: log.carbs, fat: log.fat, goals: goals)

                HStack(spacing: 8) {
                    macroStat("蛋白质", log.protein, goals.protein, Palette.protein)
                    macroStat("碳水", log.carbs, goals.carbs, Palette.carb)
                    macroStat("脂肪", log.fat, goals.fat, Palette.fat)
                }
            }
        }
    }

    private func macroStat(_ title: String, _ value: Double, _ goal: Double, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 11)).foregroundStyle(Palette.text3)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(Fmt.int(value)).font(.system(size: 15, weight: .bold)).foregroundStyle(Palette.text)
                Text("/\(Fmt.int(goal))g").font(.system(size: 10.5)).foregroundStyle(Palette.text3)
            }
            Text("\(Int((goal > 0 ? value / goal * 100 : 0).rounded()))%")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var copyButton: some View {
        Button {
            let previous = store.day(Fmt.addDays(dayKey, -1))
            store.updateDay(dayKey) { log in
                for meal in previous.meals {
                    let copy = MealItem(
                        slot: meal.slot,
                        name: meal.name,
                        grams: meal.grams,
                        kcal: meal.kcal,
                        p: meal.p,
                        c: meal.c,
                        f: meal.f,
                        foodID: meal.foodID
                    )
                    log.meals.append(copy)
                }
            }
            Haptics.success()
            store.notify("已复制 \(previous.meals.count) 条记录", kind: .success)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "doc.on.doc").font(.system(size: 14, weight: .semibold))
                Text("复制\(isToday ? "昨天" : Fmt.shortDate(Fmt.addDays(dayKey, -1)))的 \(store.day(Fmt.addDays(dayKey, -1)).meals.count) 条记录")
                    .font(.system(size: 14, weight: .semibold))
            }
        }
        .buttonStyle(SoftButtonStyle())
    }

    private var mealsSection: some View {
        VStack(spacing: 12) {
            ForEach(MealSlot.allCases) { slot in
                let items = log.meals.filter { $0.slot == slot }
                let kcal = items.reduce(0) { $0 + $1.kcal }
                CardBox(padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            HStack(spacing: 7) {
                                Image(systemName: slot.symbol)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Palette.text2)
                                Text(slot.title)
                                    .font(.system(size: 16.5, weight: .bold))
                                    .foregroundStyle(Palette.text)
                            }
                            .contentShape(Rectangle())
                            .contextMenu {
                                if !items.isEmpty {
                                    Button {
                                        comboSource = (slot, items)
                                        comboName = "\(slot.title)·\(items.count) 样"
                                        showComboName = true
                                    } label: {
                                        Label("存为常用组合", systemImage: "square.stack.3d.up")
                                    }
                                }
                            }
                            Spacer()
                            if kcal > 0 {
                                TagPill(text: "\(Fmt.int(kcal)) kcal")
                            } else {
                                TagPill(text: "未记录", color: Palette.text3, background: Palette.bg)
                            }
                            Button {
                                target = FoodPickerTarget(slot: slot, editing: nil)
                            } label: {
                                Image(systemName: "plus")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Palette.accent)
                                    .frame(width: 30, height: 30)
                                    .background(Palette.accentSoft, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        if items.isEmpty {
                            Button {
                                target = FoodPickerTarget(slot: slot, editing: nil)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "plus").font(.system(size: 12, weight: .semibold))
                                    Text("添加\(slot.title)").font(.system(size: 13, weight: .medium))
                                }
                                .foregroundStyle(Palette.text3)
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(Palette.sepStrong, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(items) { item in
                                    Button {
                                        target = FoodPickerTarget(slot: slot, editing: item)
                                    } label: {
                                        HStack(spacing: 8) {
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(item.name)
                                                    .font(.system(size: 14.5, weight: .semibold))
                                                    .foregroundStyle(Palette.text)
                                                Text(item.grams > 0
                                     ? "\(Fmt.int(item.grams))g · 蛋白 \(Fmt.num(item.p, 1)) · 碳水 \(Fmt.num(item.c, 1)) · 脂肪 \(Fmt.num(item.f, 1))"
                                     : "蛋白 \(Fmt.num(item.p, 1)) · 碳水 \(Fmt.num(item.c, 1)) · 脂肪 \(Fmt.num(item.f, 1))")
                                                    .font(.system(size: 11))
                                                    .foregroundStyle(Palette.text3)
                                            }
                                            Spacer()
                                            Text(Fmt.int(item.kcal))
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(Palette.text2)
                                        }
                                        .padding(.vertical, 8)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    if item.id != items.last?.id {
                                        Divider().overlay(Palette.sep)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 宏量堆叠条

@MainActor
struct MacroStackBar: View {
    var protein: Double
    var carbs: Double
    var fat: Double
    var goals: Goals

    private var kcalParts: (p: Double, c: Double, f: Double) {
        (protein * 4, carbs * 4, fat * 9)
    }

    var body: some View {
        let parts = kcalParts
        let total = max(1, parts.p + parts.c + parts.f)
        GeometryReader { geo in
            HStack(spacing: 2) {
                if total > 1 {
                    Rectangle().fill(Palette.protein).frame(width: max(0, geo.size.width * parts.p / total))
                    Rectangle().fill(Palette.carb).frame(width: max(0, geo.size.width * parts.c / total))
                    Rectangle().fill(Palette.fat)
                } else {
                    Rectangle().fill(Palette.ringTrack)
                }
            }
            .clipShape(Capsule())
        }
        .frame(height: 9)
    }
}

// MARK: - 记录体重

@MainActor
struct WeightSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var weight: String = ""
    @State private var bodyFat: String = ""
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("0.0", text: $weight)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 40, weight: .heavy))
                            .multilineTextAlignment(.center)
                        Text("kg").font(.system(size: 16, weight: .medium)).foregroundStyle(Palette.text3)
                    }
                    .padding(.vertical, 6)
                } header: {
                    Text("体重")
                }

                Section {
                    TextField("可选", text: $bodyFat)
                        .keyboardType(.decimalPad)
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                } header: {
                    Text("体脂与日期")
                } footer: {
                    Text("建议每天起床后、空腹、同一条件下称重，看 7 天平均值比单日数字更可靠。")
                }
            }
            .navigationTitle("记录身体数据")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }.fontWeight(.semibold)
                }
            }
            .onAppear {
                if weight.isEmpty {
                    if let latest = store.latestWeight() {
                        weight = Fmt.num(latest.value, 1)
                    } else {
                        weight = Fmt.num(store.data.profile.weight, 1)
                    }
                }
                if let today = store.today.bodyFat { bodyFat = Fmt.num(today, 1) }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        guard let value = Double(weight.replacingOccurrences(of: ",", with: ".")), value > 0 else {
            store.notify("请输入体重", kind: .warn)
            return
        }
        let fat = Double(bodyFat.replacingOccurrences(of: ",", with: "."))
        store.logBody(weight: value, bodyFat: fat, key: Fmt.key(date))
        Haptics.success()
        store.notify("已记录体重", kind: .success)
        dismiss()
    }
}
