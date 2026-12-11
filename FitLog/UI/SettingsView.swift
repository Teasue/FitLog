import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor
struct SettingsView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var showImporter = false
    @State private var confirmReset = false
    @State private var exportURL: URL?

    var body: some View {
        NavigationStack {
            Form {
                profileSection
                goalsSection
                reminderSection
            budgetSection
            trainingSection
                    appearanceSection
                dataSection
                aboutSection
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        store.writeNow()
                        dismiss()
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json, .plainText, .data],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .confirmationDialog("清空全部数据？", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("清空", role: .destructive) {
                    store.eraseAll()
                    store.notify("已清空")
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("所有饮食、训练、体重记录都会被删除，且无法恢复。建议先导出备份。")
            }
            .onAppear {
                exportURL = store.exportFileURL()
            }
        }
    }

    // MARK: - 身体资料

    private var profileSection: some View {
        Section {
            TextField("昵称", text: store.binding(\.profile.name))

            Picker("性别", selection: store.binding(\.profile.sex)) {
                Text("男").tag("male")
                Text("女").tag("female")
            }
            .pickerStyle(.segmented)

            HStack {
                Text("年龄")
                Spacer()
                TextField("28", value: store.binding(\.profile.age), format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 60)
                Text("岁").foregroundStyle(Palette.text3)
            }

            HStack {
                Text("身高")
                Spacer()
                TextField("175", value: store.binding(\.profile.height), format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 70)
                Text("cm").foregroundStyle(Palette.text3)
            }

            HStack {
                Text("当前体重")
                Spacer()
                TextField("70", value: store.binding(\.profile.weight), format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 70)
                Text("kg").foregroundStyle(Palette.text3)
            }

            HStack {
                Text("目标体重")
                Spacer()
                TextField("65", value: store.binding(\.profile.targetWeight), format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 70)
                Text("kg").foregroundStyle(Palette.text3)
            }

            Picker("日常活动量", selection: store.binding(\.profile.activity)) {
                ForEach(SeedData.activityLevels) { level in
                    Text("\(level.title) · \(level.note)").tag(level.id)
                }
            }
        } header: {
            Text("身体资料")
        } footer: {
            let calc = Coach.autoGoals(profile: store.data.profile)
            Text("按 Mifflin-St Jeor 估算：基础代谢约 \(Fmt.int(calc.kcal / 0.85)) kcal。点下面的「自动计算」可生成目标。")
        }
    }

    // MARK: - 目标

    private var goalsSection: some View {
        Section {
            numberRow("热量", value: store.binding(\.goals.kcal), unit: "kcal", keyboard: .numberPad)
            numberRow("蛋白质", value: store.binding(\.goals.protein), unit: "g", keyboard: .decimalPad)
            numberRow("碳水", value: store.binding(\.goals.carbs), unit: "g", keyboard: .decimalPad)
            numberRow("脂肪", value: store.binding(\.goals.fat), unit: "g", keyboard: .decimalPad)
            HStack {
                Text("饮水")
                Spacer()
                TextField("2500", value: store.binding(\.goals.water), format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 70)
                Text("ml").foregroundStyle(Palette.text3)
            }
            HStack {
                Text("每周训练")
                Spacer()
                TextField("4", value: store.binding(\.goals.workoutsPerWeek), format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 50)
                Text("次").foregroundStyle(Palette.text3)
            }

            Button {
                let goals = Coach.autoGoals(profile: store.data.profile)
                store.setGoals(goals)
                Haptics.success()
                store.notify("已按 \(Fmt.int(goals.kcal)) kcal 设置目标", kind: .success)
            } label: {
                Label("按身体数据自动计算（轻减脂 −15%）", systemImage: "sparkles")
            }
        } header: {
            Text("每日目标")
        }
    }

    private func numberRow(_ title: String, value: Binding<Double>, unit: String, keyboard: UIKeyboardType) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .frame(width: 70)
            Text(unit).foregroundStyle(Palette.text3)
        }
    }

    // MARK: - 训练

    private var reminderSection: some View {
        Section {
            Toggle("提醒记录饮食", isOn: Binding(
                get: { store.data.settings.remindMeals },
                set: { on in setReminder(meals: on) }
            ))
            if store.data.settings.remindMeals {
                DatePicker("时间", selection: mealTimeBinding, displayedComponents: .hourAndMinute)
                    .environment(\.locale, Locale(identifier: "zh_CN"))
            }
            Toggle("提醒称体重", isOn: Binding(
                get: { store.data.settings.remindWeight },
                set: { on in setReminder(weight: on) }
            ))
            if store.data.settings.remindWeight {
                DatePicker("时间", selection: weightTimeBinding, displayedComponents: .hourAndMinute)
                    .environment(\.locale, Locale(identifier: "zh_CN"))
            }
        } header: {
            Text("提醒")
        } footer: {
            Text("每天固定时间弹一条本地通知，不联网、不需要账号。关掉开关就取消。")
        }
    }

    private var mealTimeBinding: Binding<Date> {
        Binding(
            get: { date(from: store.data.settings.mealReminderMinutes) },
            set: { newValue in
                let minutes = minutes(from: newValue)
                store.updateSettings { $0.mealReminderMinutes = minutes }
                syncReminders()
            }
        )
    }

    private var weightTimeBinding: Binding<Date> {
        Binding(
            get: { date(from: store.data.settings.weightReminderMinutes) },
            set: { newValue in
                let minutes = minutes(from: newValue)
                store.updateSettings { $0.weightReminderMinutes = minutes }
                syncReminders()
            }
        )
    }

    private func date(from minutes: Int) -> Date {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        return calendar.date(byAdding: .minute, value: minutes, to: start) ?? start
    }

    private func minutes(from date: Date) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    private func setReminder(meals: Bool? = nil, weight: Bool? = nil) {
        if let meals { store.updateSettings { $0.remindMeals = meals } }
        if let weight { store.updateSettings { $0.remindWeight = weight } }
        Task {
            let settings = store.data.settings
            if settings.remindMeals || settings.remindWeight {
                let granted = await Reminders.requestAuthorization()
                if !granted {
                    store.updateSettings {
                        $0.remindMeals = false
                        $0.remindWeight = false
                    }
                    store.notify("通知权限被拒绝，可在系统设置里开启", kind: .warn)
                }
            }
            syncReminders()
        }
    }

    private func syncReminders() {
        let settings = store.data.settings
        Reminders.sync(
            meals: settings.remindMeals,
            mealMinutes: settings.mealReminderMinutes,
            weight: settings.remindWeight,
            weightMinutes: settings.weightReminderMinutes
        )
    }

    private var budgetSection: some View {
        Section {
            Picker("训练消耗计入额度", selection: store.binding(\.settings.workoutCredit)) {
                Text("不回填").tag(0.0)
                Text("吃回一半").tag(0.5)
                Text("全额吃回").tag(1.0)
            }
        } header: {
            Text("热量额度")
        } footer: {
            Text("当日额度 = 每日目标 ＋ 训练消耗 × 比例。只统计填了消耗热量的训练（截图导入或手动填写）；App 内逐组记录没有消耗数据，按 0 处理。周统计仍用固定目标。")
        }
    }

    private var trainingSection: some View {
        Section {
            Picker("默认组间休息", selection: store.binding(\.settings.restSeconds)) {
                Text("60 秒").tag(60)
                Text("90 秒").tag(90)
                Text("120 秒").tag(120)
            }
        } header: {
            Text("训练偏好")
        } footer: {
            Text("完成一组后会自动开始倒计时，训练页里可以 +15 秒或跳过。")
        }
    }

    // MARK: - 外观

    private var appearanceSection: some View {
        Section {
            Picker("主题", selection: store.binding(\.settings.theme)) {
                ForEach(ThemeMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text("外观")
        }
    }

    // MARK: - 数据

    private var dataSection: some View {
        Section {
            if let exportURL {
                ShareLink(item: exportURL) {
                    Label("导出备份（JSON）", systemImage: "square.and.arrow.up")
                }
            }
            Button {
                showImporter = true
            } label: {
                Label("导入备份", systemImage: "square.and.arrow.down")
            }
            Button(role: .destructive) {
                confirmReset = true
            } label: {
                Label("清空全部数据", systemImage: "trash")
            }
        } header: {
            Text("数据")
        } footer: {
            Text("数据保存在本机（Application Support），不会上传服务器。换机前请先导出备份。")
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Text("版本")
                Spacer()
                Text("1.0.0").foregroundStyle(Palette.text3)
            }
            HStack {
                Text("数据")
                Spacer()
                Text("\(store.data.days.count) 天记录 · \(store.data.foods.count) 种食物")
                    .foregroundStyle(Palette.text3)
            }
        } header: {
            Text("关于")
        } footer: {
            Text("FitLog · 记录日常健身与饮食")
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                try store.importJSON(text)
                Haptics.success()
                store.notify("导入成功", kind: .success)
                dismiss()
            } catch {
                store.notify(error.localizedDescription, kind: .danger)
            }
        case .failure(let error):
            store.notify(error.localizedDescription, kind: .danger)
        }
    }
}
