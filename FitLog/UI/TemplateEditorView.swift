import SwiftUI
import UIKit

@MainActor
struct TemplateEditorView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var template: WorkoutTemplate?

    @State private var name = ""
    @State private var note = ""
    @State private var exercises: [TemplateExercise] = []
    @State private var loaded = false
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section("模板信息") {
                    TextField("名称，例如 推 · 胸肩三头", text: $name)
                    TextField("备注（可选）", text: $note)
                }

                Section {
                    ForEach($exercises) { $exercise in
                        VStack(alignment: .leading, spacing: 6) {
                            TextField("动作名称", text: $exercise.name)
                                .font(.system(size: 16, weight: .semibold))
                            HStack(spacing: 8) {
                                smallField("组", value: $exercise.sets)
                                smallField("次", value: $exercise.reps)
                                smallField("kg", value: $exercise.weight)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        exercises.remove(atOffsets: offsets)
                    }

                    Button {
                        exercises.append(TemplateExercise(name: "", sets: 4, reps: 8, weight: 0))
                    } label: {
                        Label("添加动作", systemImage: "plus.circle.fill")
                    }
                } header: {
                    Text("动作")
                } footer: {
                    Text("组数 × 次数是训练时的默认目标，实际重量可以边练边改。左滑可删除动作。")
                }

                if template != nil {
                    Section {
                        Button("删除这个模板", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .navigationTitle(template == nil ? "新建模板" : "编辑模板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }.fontWeight(.semibold)
                }
            }
            .confirmationDialog("删除模板？", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("删除", role: .destructive) {
                    if let template { store.deleteTemplate(id: template.id) }
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("历史训练记录不会受影响。")
            }
            .onAppear(perform: load)
        }
    }

    private func smallField(_ unit: String, value: Binding<Int>) -> some View {
        HStack(spacing: 3) {
            TextField("0", value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 38)
            Text(unit).font(.system(size: 11)).foregroundStyle(Palette.text3)
        }
        .padding(.horizontal, 8)
        .frame(height: 32)
        .background(Palette.bg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func smallField(_ unit: String, value: Binding<Double>) -> some View {
        HStack(spacing: 3) {
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 44)
            Text(unit).font(.system(size: 11)).foregroundStyle(Palette.text3)
        }
        .padding(.horizontal, 8)
        .frame(height: 32)
        .background(Palette.bg, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let template {
            name = template.name
            note = template.note
            exercises = template.exercises
        } else {
            exercises = [TemplateExercise(name: "", sets: 4, reps: 8, weight: 0)]
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            store.notify("请填写模板名称", kind: .warn)
            return
        }
        let valid = exercises
            .map { TemplateExercise(name: $0.name.trimmingCharacters(in: .whitespaces), sets: max(1, $0.sets), reps: max(1, $0.reps), weight: $0.weight) }
            .filter { !$0.name.isEmpty }
        guard !valid.isEmpty else {
            store.notify("至少添加一个动作", kind: .warn)
            return
        }

        let result = WorkoutTemplate(
            name: trimmed,
            note: note,
            exercises: valid
        )
        if let template {
            var edited = result
            edited.id = template.id
            store.saveTemplate(edited)
        } else {
            store.saveTemplate(result)
        }
        Haptics.success()
        store.notify(template == nil ? "模板已创建" : "模板已更新", kind: .success)
        dismiss()
    }
}
