import SwiftUI
import PhotosUI
import UIKit
import Vision

@MainActor
struct TrainView: View {
    @Environment(AppStore.self) private var store
    @State private var showNewTemplate = false
    @State private var editingTemplate: WorkoutTemplate?
    @State private var detailWorkout: Workout?
    @State private var showImport = false
    @State private var deleteTarget: Workout?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let session = store.data.session {
                        sessionBanner(session)
                    }

                    if let deleted = store.deletedWorkout {
                        HStack(spacing: 10) {
                            Image(systemName: "trash")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text2)
                            Text("已删除「\(deleted.workout.name)」")
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.text2)
                            Spacer()
                            Button("撤销") {
                                store.undoRemoveWorkout()
                                Haptics.success()
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.accent)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.sep, lineWidth: 1))
                    }

                    SectionHeader(title: "训练模板")
                        .padding(.horizontal, 4)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.data.templates) { template in
                            templateCard(template)
                        }
                        addTemplateCard
                    }

                    Button {
                        if store.data.session != nil {
                            store.presentSession = true
                        } else {
                            store.startFreeSession()
                            Haptics.rigid()
                        }
                    } label: {
                        HStack(spacing: 11) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.accent)
                                .frame(width: 34, height: 34)
                                .background(Palette.bg, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) {
                                Text("自由训练").font(.system(size: 14.5, weight: .semibold)).foregroundStyle(Palette.text)
                                Text("不套模板，边练边加动作").font(.system(size: 11.5)).foregroundStyle(Palette.text3)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Palette.text3)
                        }
                        .padding(14)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Palette.sepStrong, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        )
                    }
                    .buttonStyle(.plain)

                    SectionHeader(title: "训练记录", trailing: history.isEmpty ? nil : "\(history.count) 条")
                        .padding(.horizontal, 4)

                    historySection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationTitle("训练")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showImport = true
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .accessibilityLabel("导入训练截图")
                }
            }
            .sheet(isPresented: $showImport) {
                WorkoutImportSheet()
            }
            .alert(
                "删除「\(deleteTarget?.name ?? "训练记录")」？",
                isPresented: Binding(
                    get: { deleteTarget != nil },
                    set: { if !$0 { deleteTarget = nil } }
                )
            ) {
                Button("删除", role: .destructive) {
                    if let workout = deleteTarget {
                        store.removeWorkout(id: workout.id, key: Fmt.key(workout.date))
                        store.notify("已删除训练记录")
                        Haptics.warn()
                    }
                    deleteTarget = nil
                }
                Button("取消", role: .cancel) { deleteTarget = nil }
            } message: {
                Text("这条记录会从当天删除，无法恢复。")
            }
            .sheet(isPresented: $showNewTemplate) {
                TemplateEditorView(template: nil)
            }
            .sheet(item: $editingTemplate) { template in
                TemplateEditorView(template: template)
            }
            .sheet(item: $detailWorkout) { workout in
                WorkoutSummarySheet(workout: workout)
            }
        }
    }

    private func sessionBanner(_ session: WorkoutSession) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Circle().fill(Palette.good).frame(width: 6, height: 6)
                    Text("训练进行中").font(.system(size: 11.5, weight: .bold)).foregroundStyle(Palette.good)
                }
                Text(session.name).font(.system(size: 18, weight: .bold)).foregroundStyle(Palette.text)
                Text("\(session.exercises.count) 个动作 · \(session.doneSets)/\(session.totalSets) 组已完成")
                    .font(.system(size: 12)).foregroundStyle(Palette.text3)
            }
            Spacer()
            Button("继续") {
                store.presentSession = true
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(height: 38)
            .background(Palette.accent, in: Capsule())
        }
        .padding(16)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.accent.opacity(0.25), lineWidth: 1))
    }

    private func templateCard(_ template: WorkoutTemplate) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text(template.name)
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 2)
                Button {
                    editingTemplate = template
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.text3)
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
            }

            Text(template.note.isEmpty ? template.exercises.prefix(2).map { $0.name }.joined(separator: " · ") : template.note)
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.text3)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)

            Text("\(template.exercises.count) 个动作 · 约 \(estimatedMinutes(template)) 分钟")
                .font(.system(size: 10.5))
                .foregroundStyle(Palette.text3)
                .padding(.top, 8)

            Spacer(minLength: 8)

            Button {
                store.startSession(template: template)
                Haptics.rigid()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "play.fill").font(.system(size: 10, weight: .bold))
                    Text("开始").font(.system(size: 12.5, weight: .bold))
                }
                .foregroundStyle(Palette.accent)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(13)
        .frame(minHeight: 150)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Palette.sep, lineWidth: 1))
    }

    private var addTemplateCard: some View {
        Button {
            showNewTemplate = true
        } label: {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Palette.accent)
                    .frame(width: 40, height: 40)
                    .background(Palette.accentSoft, in: Circle())
                Text("新建模板").font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.text2)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 150)
            .background(Palette.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Palette.sepStrong, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
        }
        .buttonStyle(.plain)
    }

    private var history: [(key: String, workout: Workout)] {
        store.data.days.keys.sorted(by: >).flatMap { key in
            store.day(key).workouts.map { (key, $0) }
        }
    }

    /// 历史行。必须用 workout.id 当身份标识：用数组下标做 id 时，
    /// 删除会让下标整体前移，SwiftUI 更新时越界崩溃（2026-12-08 修）。
    private struct HistoryEntry: Identifiable {
        var key: String
        var workout: Workout
        var id: String { workout.id }
    }

    private var recentHistory: [HistoryEntry] {
        history.prefix(20).map { HistoryEntry(key: $0.key, workout: $0.workout) }
    }

    private var historySection: some View {
        Group {
            if history.isEmpty {
                CardBox {
                    EmptyHint(symbol: "dumbbell.fill", title: "还没有训练记录", message: "选一个模板开始今天的训练，组数、重量、次数都会被记录下来。")
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(recentHistory) { entry in
                        Button {
                            detailWorkout = entry.workout
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(Fmt.shortDate(entry.key))
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(Palette.text2)
                                    Text(Fmt.weekday(entry.key))
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(Palette.text3)
                                }
                                .frame(width: 42, alignment: .leading)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(entry.workout.name)
                                        .font(.system(size: 14.5, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text(historyDetail(entry.workout))
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(Palette.text3)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.text3)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(role: .destructive) {
                                deleteTarget = entry.workout
                            } label: {
                                Label("删除这条记录", systemImage: "trash")
                            }
                        }
                        if entry.id != recentHistory.last?.id {
                            Divider().overlay(Palette.sep)
                        }
                    }
                }
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.sep, lineWidth: 1))
            }
        }
    }

    private func historyDetail(_ workout: Workout) -> String {
        if workout.sets.isEmpty {
            var parts = [Fmt.duration(workout.duration)]
            if let energy = workout.energyKcal { parts.append("\(Fmt.int(energy)) kcal") }
            parts.append(workout.source ?? "手动记录")
            return parts.joined(separator: " · ")
        }
        return "\(Fmt.duration(workout.duration)) · \(workout.doneCount) 组 · \(Fmt.int(workout.volume)) kg"
    }

    private func estimatedMinutes(_ template: WorkoutTemplate) -> Int {
        max(15, template.exercises.reduce(0) { $0 + $1.sets } * 3)
    }
}

// MARK: - 训练详情

@MainActor
struct WorkoutSummarySheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var workout: Workout

    @State private var confirmDelete = false

    private var byExercise: [(name: String, sets: Int, volume: Double, best: Double)] {
        var order: [String] = []
        var map: [String: (Int, Double, Double)] = [:]
        for set in workout.sets {
            if map[set.exercise] == nil {
                order.append(set.exercise)
                map[set.exercise] = (0, 0, 0)
            }
            var entry = map[set.exercise]!
            entry.0 += 1
            entry.1 += set.weight * set.reps
            entry.2 = max(entry.2, set.weight)
            map[set.exercise] = entry
        }
        return order.map { ($0, map[$0]!.0, map[$0]!.1, map[$0]!.2) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 10) {
                        summaryTile(Fmt.duration(workout.duration), "时长")
                        if workout.sets.isEmpty {
                            summaryTile(workout.energyKcal.map { Fmt.int($0) } ?? "—", "消耗 kcal")
                            summaryTile(workout.source ?? "记录", "来源")
                        } else {
                            summaryTile("\(workout.sets.count)", "组数")
                            summaryTile(Fmt.int(workout.volume), "容量 kg")
                        }
                    }

                    if workout.sets.isEmpty, let energy = workout.energyKcal {
                        CardBox {
                            HStack(spacing: 10) {
                                Image(systemName: "flame.fill").foregroundStyle(Palette.warn)
                                Text("这次训练大约消耗 \(Fmt.int(energy)) 千卡，没有逐组数据。")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(Palette.text2)
                                Spacer(minLength: 0)
                            }
                        }
                    }

                    if !byExercise.isEmpty {
                        CardBox {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("动作明细")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Palette.text3)
                                    .padding(.bottom, 8)
                                ForEach(byExercise.indices, id: \.self) { index in
                                    let row = byExercise[index]
                                    HStack {
                                        Text(row.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.text)
                                        Spacer()
                                        Text("\(row.sets) 组 · 最大 \(Fmt.num(row.best, 1))kg")
                                            .font(.system(size: 11))
                                            .foregroundStyle(Palette.text3)
                                        Text(Fmt.int(row.volume))
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                            .frame(width: 54, alignment: .trailing)
                                    }
                                    .padding(.vertical, 9)
                                    if index != byExercise.count - 1 {
                                        Divider().overlay(Palette.sep)
                                    }
                                }
                            }
                        }
                    }

                    Text("\(Fmt.relDay(Fmt.key(workout.date))) · \(Fmt.timeHM(workout.start))")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.text3)

                    Button("删除这条训练记录") {
                        confirmDelete = true
                    }
                    .buttonStyle(GhostButtonStyle(danger: true))
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(Palette.bg)
            .navigationTitle(workout.name)
            .navigationBarTitleDisplayMode(.inline)
            .alert("删除这条训练记录？", isPresented: $confirmDelete) {
                Button("删除", role: .destructive) {
                    store.removeWorkout(id: workout.id, key: Fmt.key(workout.date))
                    store.notify("已删除训练记录")
                    Haptics.warn()
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("「\(workout.name)」会从 \(Fmt.shortDate(Fmt.key(workout.date))) 的记录里移除，无法恢复。")
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func summaryTile(_ value: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 18, weight: .heavy)).foregroundStyle(Palette.text).minimumScaleFactor(0.7).lineLimit(1)
            Text(title).font(.system(size: 10.5)).foregroundStyle(Palette.text3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - 训练截图导入

@MainActor
struct WorkoutImportSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var picked: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var scanning = false
    @State private var rawLines: [String] = []
    @State private var showRaw = false

    @State private var name = ""
    @State private var date = Date()
    @State private var minutes = ""
    @State private var energy = ""

    private var durationSeconds: TimeInterval {
        max(0, (Double(minutes.replacingOccurrences(of: ",", with: ".")) ?? 0) * 60)
    }

    private var energyValue: Double? {
        let value = Double(energy.replacingOccurrences(of: ",", with: ".")) ?? 0
        return value > 0 ? value : nil
    }

    var body: some View {
        let hasImage = image != nil
        let isScanning = scanning
        return NavigationStack {
            Form {
                Section {
                    PhotosPicker(selection: $picked, matching: .images) {
                        HStack(spacing: 10) {
                            Image(systemName: hasImage ? "arrow.triangle.2.circlepath" : "photo.badge.plus")
                                .foregroundStyle(Palette.accent)
                            Text(hasImage ? "换一张截图" : "选择训练截图")
                            Spacer()
                            if isScanning {
                                ProgressView().scaleEffect(0.85)
                            }
                        }
                    }
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 190)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .frame(maxWidth: .infinity)
                    }
                } header: {
                    Text("训练截图")
                } footer: {
                    Text("Apple 健身、Keep、手表 App 的训练详情截图都行。文字识别在本机完成，不会上传。识别后可以直接改。")
                }

                Section("训练信息") {
                    TextField("训练名称", text: $name)
                    HStack {
                        Text("时长")
                        Spacer()
                        TextField("0", text: $minutes)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("分钟").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("消耗")
                        Spacer()
                        TextField("0", text: $energy)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text("千卡").foregroundStyle(.secondary)
                    }
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                }

                if !rawLines.isEmpty {
                    Section {
                        DisclosureGroup("识别到的文字（\(rawLines.count) 行）", isExpanded: $showRaw) {
                            Text(rawLines.joined(separator: "\n"))
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("导入训练")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                        .disabled(durationSeconds <= 0 && energyValue == nil)
                }
            }
            .onChange(of: picked) { _, item in
                guard let item else { return }
                Task { await load(item) }
            }
        }
    }

    private func load(_ item: PhotosPickerItem) async {
        scanning = true
        defer { scanning = false }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let picked = UIImage(data: data) else { return }
        image = picked
        let lines = await recognizeText(picked)
        rawLines = lines
        apply(WorkoutScan.parse(lines: lines))
    }

    private func apply(_ scan: WorkoutScan) {
        if let value = scan.name, !value.isEmpty { name = value }
        if let duration = scan.duration { minutes = String(Int((duration / 60).rounded())) }
        if let kcal = scan.energyKcal { energy = String(Int(kcal.rounded())) }
        if let day = scan.date { date = day }
        if name.isEmpty { name = "训练" }
    }

    private func save() {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        var startComponents = components
        startComponents.hour = 19
        startComponents.minute = 0
        let start = calendar.date(from: startComponents) ?? date
        let seconds = max(durationSeconds, 60)
        let end = start.addingTimeInterval(seconds)
        let ms = { (d: Date) in d.timeIntervalSince1970 * 1000 }

        let workout = Workout(
            name: name.trimmingCharacters(in: .whitespaces).isEmpty ? "训练" : name,
            templateID: nil,
            start: ms(start),
            end: ms(end),
            sets: [],
            energyKcal: energyValue,
            source: rawLines.isEmpty ? "手动记录" : "截图导入"
        )
        store.updateDay(Fmt.key(date)) { $0.workouts.append(workout) }
        Haptics.success()
        store.notify("已记入 \(Fmt.shortDate(Fmt.key(date)))", kind: .success)
        dismiss()
    }
}

/// 用系统 Vision 做中文文字识别（离线）
func recognizeText(_ image: UIImage) async -> [String] {
    guard let cgImage = image.cgImage else { return [] }
    return await withCheckedContinuation { continuation in
        let request = VNRecognizeTextRequest { request, _ in
            let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
            let lines = observations.compactMap { $0.topCandidates(1).first?.string }
            continuation.resume(returning: lines)
        }
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        request.usesLanguageCorrection = true
        DispatchQueue.global(qos: .userInitiated).async {
            try? VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
        }
    }
}
