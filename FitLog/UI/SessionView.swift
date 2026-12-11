import SwiftUI
import Combine

@MainActor
struct SessionView: View {
    @Environment(AppStore.self) private var store

    @State private var now = Date()
    @State private var restEnd: Date?
    @State private var restTotal: TimeInterval = 90
    @State private var summary: Workout?
    @State private var showAddExercise = false
    @State private var confirmCancel = false
    @State private var confirmFinish = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var session: WorkoutSession? { store.data.session }

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()

            if let session {
                VStack(spacing: 0) {
                    header(session)
                    progressBar(session)
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(session.exercises.indices, id: \.self) { index in
                                exerciseCard(session.exercises[index], index: index)
                            }
                            Button {
                                showAddExercise = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "plus").font(.system(size: 14, weight: .semibold))
                                    Text("添加动作").font(.system(size: 15, weight: .semibold))
                                }
                            }
                            .buttonStyle(SoftButtonStyle())

                            Button("放弃本次训练") { confirmCancel = true }
                                .buttonStyle(GhostButtonStyle(danger: true))
                                .padding(.top, 4)
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 14)
                        .padding(.bottom, 140)
                    }
                }
            } else {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("正在保存训练…").font(.system(size: 13)).foregroundStyle(Palette.text3)
                }
            }

            VStack {
                Spacer()
                if let restEnd, restEnd > now {
                    restBar(remaining: restEnd.timeIntervalSince(now))
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
        .onReceive(ticker) { date in
            now = date
            if let end = restEnd, date >= end {
                restEnd = nil
                Haptics.success()
                store.notify("休息结束，继续下一组", kind: .success)
            }
        }
        .interactiveDismissDisabled()
        .sheet(item: $summary, onDismiss: {
            store.presentSession = false
        }) { workout in
            WorkoutSummarySheet(workout: workout)
        }
        .sheet(isPresented: $showAddExercise) {
            AddExerciseSheet { name, sets, reps in
                store.addExerciseToSession(name: name, sets: sets, reps: reps)
            }
        }
        .confirmationDialog("放弃本次训练？", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("放弃", role: .destructive) {
                store.cancelSession()
            }
            Button("继续训练", role: .cancel) {}
        } message: {
            Text("这次已记录的数据不会被保存。")
        }
        .alert("还没有完成任何一组", isPresented: $confirmFinish) {
            Button("继续训练", role: .cancel) {}
            Button("结束训练", role: .destructive) {
                if let workout = store.finishSession() {
                    Haptics.success()
                    summary = workout
                }
            }
        } message: {
            Text("确定要结束这次训练吗？没有勾选完成的组不会计入记录。")
        }
    }

    // MARK: - 头部

    private func header(_ session: WorkoutSession) -> some View {
        HStack(spacing: 10) {
            Button {
                confirmCancel = true
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text2)
                    .frame(width: 38, height: 38)
                    .background(Palette.card, in: Circle())
            }
            .buttonStyle(.plain)

            VStack(spacing: 1) {
                Text(session.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .lineLimit(1)
                Text("\(Fmt.mmss(now.timeIntervalSince(session.startDate))) · \(Fmt.int(session.volume)) kg")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Palette.text2)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity)

            Button("完成") { finish() }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .frame(height: 38)
                .background(
                    LinearGradient(colors: [Palette.accent2, Palette.accent], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Capsule()
                )
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }

    private func progressBar(_ session: WorkoutSession) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Palette.ringTrack)
                Rectangle()
                    .fill(LinearGradient(colors: [Palette.accent2, Palette.accent], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * (session.totalSets > 0 ? Double(session.doneSets) / Double(session.totalSets) : 0))
            }
        }
        .frame(height: 3)
    }

    /// 「上次 60kg×8×3（12/6）· 建议 62.5kg」
    private func hintText(_ last: (date: String, sets: Int, weight: Double, reps: Double)) -> String {
        var text = "上次 \(Fmt.num(last.weight, 1))kg×\(Fmt.num(last.reps, 0))×\(last.sets)（\(Fmt.shortDate(last.date))）"
        if last.weight > 0 {
            let step = last.weight >= 40 ? 2.5 : (last.weight >= 10 ? 1.0 : 0.5)
            text += " · 试试 \(Fmt.num(last.weight + step, 1))kg"
        }
        return text
    }

    // MARK: - 动作卡

    private func exerciseCard(_ exercise: SessionExercise, index: Int) -> some View {
        CardBox(padding: 14) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.name)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Palette.text)
                        Text("目标 \(exercise.targetSets) 组 × \(exercise.targetReps) 次")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Palette.text3)
                        if let last = store.lastPerformance(exercise: exercise.name, before: store.todayKey) {
                            Text(hintText(last))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Palette.accent.opacity(0.85))
                        }
                    }
                    Spacer()
                    TagPill(text: "\(exercise.doneCount)/\(exercise.sets.count)")
                }

                HStack(spacing: 8) {
                    Text("组").frame(width: 30)
                    Text("重量 kg").frame(maxWidth: .infinity)
                    Text("次数").frame(maxWidth: .infinity)
                    Text("").frame(width: 40)
                }
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Palette.text3)
                .padding(.top, 10)
                .padding(.bottom, 4)

                ForEach(exercise.sets.indices, id: \.self) { setIndex in
                    setRow(exerciseIndex: index, setIndex: setIndex, set: exercise.sets[setIndex], total: exercise.sets.count)
                }

                HStack(spacing: 8) {
                    Button {
                        addSet(exerciseIndex: index)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus").font(.system(size: 11, weight: .bold))
                            Text("加一组").font(.system(size: 12.5, weight: .semibold))
                        }
                    }
                    .buttonStyle(GhostButtonStyle(height: 34))

                    Button {
                        removeSet(exerciseIndex: index)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "trash").font(.system(size: 11, weight: .medium))
                            Text("删一组").font(.system(size: 12.5, weight: .semibold))
                        }
                    }
                    .buttonStyle(GhostButtonStyle(height: 34))
                }
                .padding(.top, 10)
            }
        }
    }

    private func setRow(exerciseIndex: Int, setIndex: Int, set: SessionSet, total: Int) -> some View {
        HStack(spacing: 8) {
            Text("\(setIndex + 1)")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Palette.text3)
                .frame(width: 30)

            numberField(
                value: binding(exerciseIndex: exerciseIndex, setIndex: setIndex, keyPath: \.weight),
                suffix: "kg"
            )
            numberField(
                value: binding(exerciseIndex: exerciseIndex, setIndex: setIndex, keyPath: \.reps),
                suffix: "次"
            )

            Button {
                toggleSet(exerciseIndex: exerciseIndex, setIndex: setIndex)
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(set.done ? .white : Palette.text3)
                    .frame(width: 40, height: 40)
                    .background(set.done ? Palette.good : Palette.bg, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(set.done ? Color.clear : Palette.sepStrong, lineWidth: 1.2)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    private func numberField(value: Binding<Double>, suffix: String) -> some View {
        HStack(spacing: 0) {
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 16, weight: .semibold))
                .frame(maxWidth: .infinity)
            Text(suffix)
                .font(.system(size: 9.5))
                .foregroundStyle(Palette.text3)
                .padding(.trailing, 6)
        }
        .frame(height: 40)
        .background(Palette.bg, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Palette.sep, lineWidth: 1))
    }

    // MARK: - 休息条

    private func restBar(remaining: TimeInterval) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "timer").font(.system(size: 15, weight: .medium))
            Text("休息")
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
            Text(Fmt.mmss(remaining))
                .font(.system(size: 20, weight: .heavy))
                .monospacedDigit()
            Spacer()
            Button("+15s") {
                restEnd = (restEnd ?? Date()).addingTimeInterval(15)
                restTotal += 15
            }
            .font(.system(size: 12.5, weight: .semibold))
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Button("跳过") {
                restEnd = nil
            }
            .font(.system(size: 12.5, weight: .semibold))
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .frame(height: 58)
        .background(Color(hex: "#14151B").opacity(0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .bottom) {
            GeometryReader { geo in
                let progress = restTotal > 0 ? min(1, remaining / restTotal) : 0
                Capsule()
                    .fill(LinearGradient(colors: [Palette.accent2, Palette.accent], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * progress, height: 3)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
    }

    // MARK: - 操作

    private func binding(exerciseIndex: Int, setIndex: Int, keyPath: WritableKeyPath<SessionSet, Double>) -> Binding<Double> {
        Binding(
            get: {
                guard let session = store.data.session,
                      session.exercises.indices.contains(exerciseIndex),
                      session.exercises[exerciseIndex].sets.indices.contains(setIndex)
                else { return 0 }
                return session.exercises[exerciseIndex].sets[setIndex][keyPath: keyPath]
            },
            set: { newValue in
                store.updateSession { session in
                    guard session.exercises.indices.contains(exerciseIndex),
                          session.exercises[exerciseIndex].sets.indices.contains(setIndex)
                    else { return }
                    session.exercises[exerciseIndex].sets[setIndex][keyPath: keyPath] = newValue
                }
            }
        )
    }

    private func toggleSet(exerciseIndex: Int, setIndex: Int) {
        guard let session = store.data.session,
              session.exercises.indices.contains(exerciseIndex),
              session.exercises[exerciseIndex].sets.indices.contains(setIndex)
        else { return }
        let willBeDone = !session.exercises[exerciseIndex].sets[setIndex].done
        store.updateSession { session in
            session.exercises[exerciseIndex].sets[setIndex].done = willBeDone
        }
        if willBeDone {
            Haptics.success()
            restTotal = TimeInterval(store.data.settings.restSeconds)
            restEnd = Date().addingTimeInterval(restTotal)
        }
    }

    private func addSet(exerciseIndex: Int) {
        store.updateSession { session in
            guard session.exercises.indices.contains(exerciseIndex) else { return }
            let sets = session.exercises[exerciseIndex].sets
            let last = sets.last
            session.exercises[exerciseIndex].sets.append(
                SessionSet(weight: last?.weight ?? 0, reps: last?.reps ?? Double(session.exercises[exerciseIndex].targetReps))
            )
        }
        Haptics.tap()
    }

    private func removeSet(exerciseIndex: Int) {
        store.updateSession { session in
            guard session.exercises.indices.contains(exerciseIndex),
                  session.exercises[exerciseIndex].sets.count > 1
            else { return }
            session.exercises[exerciseIndex].sets.removeLast()
        }
    }

    private func finish() {
        guard let session = store.data.session else { return }
        let done = session.doneSets
        if done == 0 {
            confirmFinish = true
            return
        }
        if let workout = store.finishSession() {
            Haptics.success()
            summary = workout
        }
    }
}

// MARK: - 添加动作

@MainActor
struct AddExerciseSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onAdd: (String, Int, Int) -> Void

    @State private var name = ""
    @State private var sets = 3
    @State private var reps = 10

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("动作名称，例如 哑铃卧推", text: $name)
                }
                Section {
                    Stepper("组数 \(sets)", value: $sets, in: 1...12)
                    Stepper("次数 \(reps)", value: $reps, in: 1...60)
                } header: {
                    Text("计划")
                } footer: {
                    Text("添加后可以逐组修改实际重量和次数。")
                }
                Section {
                    ForEach(SeedData.exerciseLibrary.prefix(10), id: \.self) { item in
                        Button(item) { name = item }
                            .foregroundStyle(Palette.text)
                    }
                } header: {
                    Text("常用动作")
                }
            }
            .navigationTitle("添加动作")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("添加") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        onAdd(trimmed, sets, reps)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
