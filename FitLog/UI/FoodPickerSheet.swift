import SwiftUI
import PhotosUI
import UIKit

struct FoodRoute: Hashable {
    var food: Food
    var editingID: String?
    var grams: Double
}

struct QuantityPreset: Identifiable {
    var grams: Double
    var label: String
    var id: Double { grams }
}

@MainActor
struct FoodPickerSheet: View {
    @Environment(AppStore.self) private var store

    let key: String
    let slot: MealSlot
    var editing: MealItem? = nil
    let onFinish: () -> Void

    @State private var query = ""
    @State private var tab: PickerTab = .favorite
    @State private var route: FoodRoute?
    @State private var showCustom = false
    @State private var deleteFood: Food?
    @State private var showQuickMeal = false

    enum PickerTab: String, CaseIterable, Hashable {
        case favorite = "常用"
        case recent = "最近"
        case all = "全部"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                searchField
                Picker("分类", selection: $tab) {
                    ForEach(PickerTab.allCases, id: \.self) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                ScrollView {
                    LazyVStack(spacing: 0) {
                        if query.isEmpty, !store.data.combos.isEmpty {
                            comboSection
                        }
                        if foods.isEmpty {
                            EmptyHint(
                                symbol: "magnifyingglass",
                                title: query.isEmpty ? "还没有记录" : "没有找到这个食物",
                                message: query.isEmpty ? "点下面的「自定义食物」手动录入，或先收藏常吃的食物。" : "换个关键词试试，或自定义录入。"
                            )
                            .padding(.top, 40)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(foods) { food in
                                    foodRow(food)
                                    if food.id != foods.last?.id {
                                        Divider().overlay(Palette.sep)
                                    }
                                }
                            }
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .padding(.horizontal, 16)
                        }

                        VStack(spacing: 8) {
                            Button {
                                showCustom = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "plus").font(.system(size: 14, weight: .semibold))
                                    Text("自定义食物（存进食物库）").font(.system(size: 15, weight: .semibold))
                                }
                            }
                            .buttonStyle(SoftButtonStyle())

                            Button {
                                showQuickMeal = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "square.and.pencil").font(.system(size: 14, weight: .semibold))
                                    Text("只填营养数据（不保存食物）").font(.system(size: 15, weight: .semibold))
                                }
                            }
                            .buttonStyle(GhostButtonStyle())
                        }
                        .padding(16)
                    }
                }
            }
            .background(Palette.bg)
            .navigationTitle("添加到\(slot.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { onFinish() }
                }
            }
            .navigationDestination(item: $route) { item in
                FoodQuantityView(route: item, key: key, slot: slot, onFinish: onFinish)
            }
            .alert(
                "删除「\(deleteFood?.name ?? "")」？",
                isPresented: Binding(get: { deleteFood != nil }, set: { if !$0 { deleteFood = nil } })
            ) {
                Button("删除", role: .destructive) {
                    if let food = deleteFood {
                        store.removeFood(id: food.id)
                        store.notify("已删除食物", kind: .success)
                    }
                    deleteFood = nil
                }
                Button("取消", role: .cancel) { deleteFood = nil }
            } message: {
                Text("只从食物库移除，已记录的饮食不受影响。")
            }
            .sheet(isPresented: $showQuickMeal) {
                QuickMealSheet(slot: slot) { item in
                    showQuickMeal = false
                    store.addMeal(item, to: key)
                    store.notify("已记录 \(item.name) \(Fmt.int(item.kcal)) kcal", kind: .success)
                    onFinish()
                }
            }
            .sheet(isPresented: $showCustom) {
                CustomFoodSheet { food in
                    showCustom = false
                    store.addFood(food)
                    route = FoodRoute(food: food, editingID: nil, grams: food.base)
                }
            }
            .onAppear {
                guard let editing, route == nil else { return }
                let food = store.data.foods.first { $0.id == editing.foodID }
                    ?? Food(
                        name: editing.name,
                        kcal: editing.grams > 0 ? editing.kcal / editing.grams * 100 : editing.kcal,
                        p: editing.grams > 0 ? editing.p / editing.grams * 100 : editing.p,
                        c: editing.grams > 0 ? editing.c / editing.grams * 100 : editing.c,
                        f: editing.grams > 0 ? editing.f / editing.grams * 100 : editing.f
                    )
                route = FoodRoute(food: food, editingID: editing.id, grams: editing.grams > 0 ? editing.grams : 100)
            }
        }
    }

    private var comboSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("常用组合")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Palette.text3)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(store.data.combos) { combo in
                    Button {
                        store.applyCombo(combo, to: key, slot: slot)
                        Haptics.success()
                        store.notify("已记入「\(combo.name)」\(combo.items.count) 样", kind: .success)
                        onFinish()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "square.stack.3d.up.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Palette.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(combo.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(combo.items.map(\.name).joined(separator: "、"))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.text3)
                                    .lineLimit(1)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(Fmt.int(combo.kcal))
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Palette.text)
                                Text("kcal").font(.system(size: 9.5)).foregroundStyle(Palette.text3)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            store.removeCombo(id: combo.id)
                        } label: {
                            Label("删除组合", systemImage: "trash")
                        }
                    }
                    if combo.id != store.data.combos.last?.id {
                        Divider().overlay(Palette.sep)
                    }
                }
            }
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Palette.text3)
            TextField("搜索食物，如 鸡胸肉", text: $query)
                .font(.system(size: 16))
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Palette.text3)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func foodRow(_ food: Food) -> some View {
        HStack(spacing: 10) {
            Button {
                route = FoodRoute(food: food, editingID: nil, grams: food.servingGrams)
            } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(food.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("\(food.baseLabel) · 蛋白 \(Fmt.num(food.p, 1)) · 碳水 \(Fmt.num(food.c, 1)) · 脂肪 \(Fmt.num(food.f, 1))")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.text3)
                            .lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(Fmt.int(food.kcal))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Palette.text)
                        Text("kcal").font(.system(size: 9.5)).foregroundStyle(Palette.text3)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                store.toggleFavorite(food.id)
                Haptics.tap()
            } label: {
                Image(systemName: store.data.favorites.contains(food.id) ? "star.fill" : "star")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(store.data.favorites.contains(food.id) ? Palette.warn : Palette.text3.opacity(0.7))
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .contextMenu {
            if food.isCustom {
                Button(role: .destructive) {
                    deleteFood = food
                } label: {
                    Label("删除这个自定义食物", systemImage: "trash")
                }
            }
        }
    }

    private var foods: [Food] {
        if !query.trimmingCharacters(in: .whitespaces).isEmpty {
            return store.data.foods.filter { $0.name.localizedCaseInsensitiveContains(query) }
        }
        switch tab {
        case .favorite:
            return store.data.favorites.compactMap { id in store.data.foods.first { $0.id == id } }
        case .recent:
            return store.data.recent.compactMap { id in store.data.foods.first { $0.id == id } }
        case .all:
            return store.data.foods
        }
    }
}

// MARK: - 份量

@MainActor
struct FoodQuantityView: View {
    @Environment(AppStore.self) private var store

    let route: FoodRoute
    let key: String
    let slot: MealSlot
    let onFinish: () -> Void

    @State private var text: String

    init(route: FoodRoute, key: String, slot: MealSlot, onFinish: @escaping () -> Void) {
        self.route = route
        self.key = key
        self.slot = slot
        self.onFinish = onFinish
        _text = State(initialValue: String(Int(route.grams.rounded())))
    }

    private var grams: Double {
        max(0, Double(text.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }

    private var preview: (kcal: Double, p: Double, c: Double, f: Double) {
        route.food.nutrition(grams: grams)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 6) {
                    Text("份量")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.text2)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        TextField("0", text: $text)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.center)
                            .font(.system(size: 46, weight: .heavy))
                            .frame(width: 150)
                        Text("g").font(.system(size: 16, weight: .medium)).foregroundStyle(Palette.text3)
                    }
                    .padding(.bottom, 6)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(Palette.sepStrong).frame(height: 2).frame(width: 140)
                    }

                    HStack(spacing: 8) {
                        ForEach(presets) { preset in
                            Button {
                                text = String(Int(preset.grams))
                            } label: {
                                Text(preset.label)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(text == String(Int(preset.grams)) ? Color.white : Palette.text2)
                                    .padding(.horizontal, 13)
                                    .frame(height: 32)
                                    .background(text == String(Int(preset.grams)) ? Palette.text : Palette.card, in: Capsule())
                                    .overlay(Capsule().stroke(Palette.sep, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 10)
                }
                .padding(.top, 18)

                VStack(spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(Fmt.int(preview.kcal))
                            .font(.system(size: 30, weight: .heavy))
                            .foregroundStyle(Palette.text)
                        Text("kcal").font(.system(size: 12)).foregroundStyle(Palette.text3)
                    }
                    HStack(spacing: 22) {
                        macroPreview("蛋白", preview.p, Palette.protein)
                        macroPreview("碳水", preview.c, Palette.carb)
                        macroPreview("脂肪", preview.f, Palette.fat)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Palette.bg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(spacing: 8) {
                    Button(route.editingID == nil ? "添加 · \(Fmt.int(preview.kcal)) kcal" : "保存修改") {
                        save()
                    }
                    .buttonStyle(AccentButtonStyle())
                    .disabled(grams <= 0)

                    if let editingID = route.editingID {
                        Button("删除这条记录") {
                            store.removeMeal(id: editingID, key: key)
                            Haptics.warn()
                            store.notify("已删除")
                            onFinish()
                        }
                        .buttonStyle(GhostButtonStyle(danger: true))
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Palette.bg)
        .navigationTitle(route.food.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func macroPreview(_ title: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.system(size: 11)).foregroundStyle(Palette.text3)
            Text("\(Fmt.num(value, 1))g").font(.system(size: 14, weight: .bold)).foregroundStyle(color)
        }
    }

    private var presets: [QuantityPreset] {
        if route.food.serving != nil {
            let unit = route.food.servingGrams
            return [
                QuantityPreset(grams: unit * 0.5, label: "半份"),
                QuantityPreset(grams: unit, label: "1 份"),
                QuantityPreset(grams: unit * 1.5, label: "1.5 份"),
                QuantityPreset(grams: unit * 2, label: "2 份"),
            ]
        }
        return [
            QuantityPreset(grams: 50, label: "50g"),
            QuantityPreset(grams: 100, label: "100g"),
            QuantityPreset(grams: 150, label: "150g"),
            QuantityPreset(grams: 200, label: "200g"),
            QuantityPreset(grams: 300, label: "300g"),
        ]
    }

    private func save() {
        guard grams > 0 else { return }
        let values = preview
        if let editingID = route.editingID {
            store.updateMeal(id: editingID, key: key) { item in
                item.grams = grams
                item.kcal = values.kcal
                item.p = values.p
                item.c = values.c
                item.f = values.f
            }
            store.notify("已更新")
        } else {
            let item = MealItem(
                slot: slot,
                name: route.food.name,
                grams: grams,
                kcal: values.kcal,
                p: values.p,
                c: values.c,
                f: values.f,
                foodID: route.food.id
            )
            store.addMeal(item, to: key)
            store.markRecent(route.food.id)
            store.notify("已记录 \(route.food.name) \(Fmt.int(values.kcal)) kcal", kind: .success)
        }
        Haptics.success()
        onFinish()
    }
}

// MARK: - 自定义食物

@MainActor
struct CustomFoodSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onSave: (Food) -> Void

    @State private var name = ""
    @State private var picked: PhotosPickerItem?
    @State private var scanning = false
    @State private var base = "100"
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""

    private func scanLabel(_ item: PhotosPickerItem) async {
        scanning = true
        defer { scanning = false }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else { return }
        let lines = await recognizeText(image)
        let scan = NutritionLabelScan.parse(lines: lines)
        if let kcal = scan.kcal { self.kcal = String(Int(kcal.rounded())) }
        if let protein = scan.protein { self.protein = String(format: "%.1f", protein) }
        if let carbs = scan.carbs { self.carbs = String(format: "%.1f", carbs) }
        if let fat = scan.fat { self.fat = String(format: "%.1f", fat) }
        self.base = String(Int(scan.base.rounded()))
        if name.trimmingCharacters(in: .whitespaces).isEmpty, let first = lines.first, first.count <= 16 {
            name = first
        }
        Haptics.tap()
    }


    var body: some View {
        let isScanning = scanning
        return NavigationStack {
            Form {
                Section {
                    PhotosPicker(selection: $picked, matching: .images) {
                        HStack(spacing: 10) {
                            Image(systemName: "text.viewfinder").foregroundStyle(Palette.accent)
                            Text(isScanning ? "正在识别…" : "拍营养成分表自动填写")
                            Spacer()
                            if isScanning { ProgressView().scaleEffect(0.85) }
                        }
                    }
                } footer: {
                    Text("拍包装背面的营养成分表，自动识别热量与三大营养素（本机识别，不上传）。识别后仍可手改。")
                }

                Section("食物名称") {
                    TextField("例如 妈妈牌红烧肉", text: $name)
                }
                Section {
                    HStack {
                        Text("这组营养值对应")
                        Spacer()
                        TextField("100", text: $base)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                        Text("g")
                            .foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("按包装上标注的份量填，比如「每份 30g」。填 100 就是常见的每 100g 营养表。")
                }
                Section {
                    TextField("热量 kcal", text: $kcal).keyboardType(.decimalPad)
                    TextField("蛋白质 g", text: $protein).keyboardType(.decimalPad)
                    TextField("碳水 g", text: $carbs).keyboardType(.decimalPad)
                    TextField("脂肪 g", text: $fat).keyboardType(.decimalPad)
                } header: {
                    Text("营养值")
                } footer: {
                    Text("不确定热量时可以只填热量，宏量留空按 0 计算。保存后会加入你的食物库。")
                }
            }
            .navigationTitle("自定义食物")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let value = Double(kcal) ?? 0
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty, value > 0 else { return }
                        let food = Food(
                            name: name.trimmingCharacters(in: .whitespaces),
                            kcal: value,
                            p: Double(protein) ?? 0,
                            c: Double(carbs) ?? 0,
                            f: Double(fat) ?? 0,
                            serving: nil,
                            grams: 100,
                            base: Double(base.replacingOccurrences(of: ",", with: ".")) ?? 100,
                            isCustom: true
                        )
                        onSave(food)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task { await scanLabel(item) }
        }
        .presentationDetents([.large])
    }
}

// MARK: - 只填营养数据（不进食物库）

@MainActor
struct QuickMealSheet: View {
    @Environment(\.dismiss) private var dismiss

    let slot: MealSlot
    var onSave: (MealItem) -> Void

    @State private var name = ""
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""

    private var kcalValue: Double {
        Double(kcal.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var canSave: Bool {
        kcalValue > 0 || !protein.isEmpty || !carbs.isEmpty || !fat.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名称（可留空）", text: $name)
                } footer: {
                    Text("只记这一餐的数字，不会加进食物库。适合外卖、聚餐这种说不清克数的情况。")
                }

                Section("这一份的营养") {
                    HStack {
                        Text("热量")
                        Spacer()
                        TextField("0", text: $kcal).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                        Text("kcal").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("蛋白质")
                        Spacer()
                        TextField("0", text: $protein).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                        Text("g").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("碳水")
                        Spacer()
                        TextField("0", text: $carbs).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                        Text("g").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("脂肪")
                        Spacer()
                        TextField("0", text: $fat).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                        Text("g").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("记录\(slot.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let item = MealItem(
            slot: slot,
            name: trimmed.isEmpty ? "快速记录" : trimmed,
            grams: 0,
            kcal: kcalValue,
            p: Double(protein.replacingOccurrences(of: ",", with: ".")) ?? 0,
            c: Double(carbs.replacingOccurrences(of: ",", with: ".")) ?? 0,
            f: Double(fat.replacingOccurrences(of: ",", with: ".")) ?? 0,
            foodID: nil
        )
        onSave(item)
        dismiss()
    }
}
