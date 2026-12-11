import Foundation
import SwiftUI
import UserNotifications

@MainActor
@Observable
final class AppStore {
    var data: AppData
    var toast: ToastMessage?
    /// 仅用于驱动训练页的全屏展示，不写入磁盘
    var presentSession = false

    private let fileURL: URL
    private var saveTask: Task<Void, Never>?

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = support.appendingPathComponent("FitLog", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("data.json")
        fileURL = url
        if let saved = Self.read(url) {
            data = saved
        } else {
            data = AppData()
        }
    }

    // MARK: - 持久化

    private static func read(_ url: URL) -> AppData? {
        guard let raw = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode(AppData.self, from: raw)
    }

    func save() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled, let self else { return }
            self.writeNow()
        }
    }

    func writeNow() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let raw = try? encoder.encode(data) else { return }
        try? raw.write(to: fileURL, options: .atomic)
    }

    func binding<T>(_ keyPath: WritableKeyPath<AppData, T>) -> Binding<T> {
        Binding(
            get: { self.data[keyPath: keyPath] },
            set: { newValue in
                self.data[keyPath: keyPath] = newValue
                self.save()
            }
        )
    }

    func notify(_ text: String, kind: ToastMessage.Kind = .normal) {
        let message = ToastMessage(text: text, kind: kind)
        toast = message
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if self.toast?.id == message.id { self.toast = nil }
        }
    }

    // MARK: - 当日数据

    var todayKey: String { Fmt.key() }

    func day(_ key: String) -> DayLog {
        data.days[key] ?? DayLog()
    }

    func updateDay(_ key: String, _ body: (inout DayLog) -> Void) {
        var log = data.days[key] ?? DayLog()
        body(&log)
        data.days[key] = log
        save()
    }

    var today: DayLog { day(todayKey) }

    func nutrition(_ key: String) -> (kcal: Double, p: Double, c: Double, f: Double) {
        let log = day(key)
        return (log.kcal, log.protein, log.carbs, log.fat)
    }

    func streak() -> Int {
        var count = 0
        var cursor = todayKey
        if !day(cursor).hasContent { cursor = Fmt.addDays(cursor, -1) }
        while day(cursor).hasContent {
            count += 1
            cursor = Fmt.addDays(cursor, -1)
            if count > 400 { break }
        }
        return count
    }

    // MARK: - 当日热量额度（含训练回填）

    /// 当天训练消耗合计；只统计填了 kcal 的训练（App 内逐组记录没有消耗数据，按 0 处理）
    func workoutEnergy(key: String? = nil) -> Double {
        let log = day(key ?? todayKey)
        return log.workouts.compactMap { $0.energyKcal }.reduce(0, +)
    }

    /// 训练换回来的额度
    func creditedKcal(key: String? = nil) -> Double {
        let ratio = min(max(data.settings.workoutCredit, 0), 1)
        return (workoutEnergy(key: key) * ratio).rounded()
    }

    /// 当日真正可吃的热量目标 = 基础目标 + 训练回填
    func kcalBudget(key: String? = nil) -> Double {
        data.goals.kcal + creditedKcal(key: key)
    }

    func latestWeight() -> (key: String, value: Double, bodyFat: Double?)? {
        let keys = data.days.keys
            .filter { (data.days[$0]?.weight ?? 0) > 0 }
            .sorted()
        guard let last = keys.last, let log = data.days[last], let w = log.weight else { return nil }
        return (last, w, log.bodyFat)
    }

    func weightSeries(days: Int = 30, endKey: String? = nil) -> [(key: String, value: Double, bodyFat: Double?)] {
        let end = endKey ?? todayKey
        var result: [(String, Double, Double?)] = []
        for offset in stride(from: days - 1, through: 0, by: -1) {
            let key = Fmt.addDays(end, -offset)
            if let log = data.days[key], let w = log.weight, w > 0 {
                result.append((key, w, log.bodyFat))
            }
        }
        return result
    }

    func lastNDays(_ n: Int) -> [String] {
        (0..<n).map { Fmt.addDays(todayKey, -(n - 1 - $0)) }
    }

    func calorieSeries(_ n: Int) -> [(key: String, value: Double)] {
        lastNDays(n).map { ($0, day($0).kcal) }
    }

    // MARK: - 饮食

    func addMeal(_ item: MealItem, to key: String? = nil) {
        let target = key ?? todayKey
        updateDay(target) { $0.meals.append(item) }
    }

    func removeMeal(id: String, key: String? = nil) {
        let target = key ?? todayKey
        updateDay(target) { $0.meals.removeAll { $0.id == id } }
    }

    func updateMeal(id: String, key: String? = nil, _ body: (inout MealItem) -> Void) {
        let target = key ?? todayKey
        updateDay(target) { log in
            guard let index = log.meals.firstIndex(where: { $0.id == id }) else { return }
            body(&log.meals[index])
        }
    }

    func markRecent(_ foodID: String) {
        var list = data.recent.filter { $0 != foodID }
        list.insert(foodID, at: 0)
        data.recent = Array(list.prefix(24))
        save()
    }

    func toggleFavorite(_ foodID: String) {
        if let index = data.favorites.firstIndex(of: foodID) {
            data.favorites.remove(at: index)
        } else {
            data.favorites.insert(foodID, at: 0)
            data.favorites = Array(data.favorites.prefix(40))
        }
        save()
    }

    // MARK: - 常用组合

    func saveCombo(name: String, from items: [MealItem]) {
        let comboItems = items.map {
            ComboItem(name: $0.name, grams: $0.grams, kcal: $0.kcal, p: $0.p, c: $0.c, f: $0.f, foodID: $0.foodID)
        }
        guard !comboItems.isEmpty else { return }
        data.combos.insert(MealCombo(name: name, items: comboItems), at: 0)
        data.combos = Array(data.combos.prefix(30))
        save()
    }

    func applyCombo(_ combo: MealCombo, to key: String, slot: MealSlot) {
        let items = combo.items.map { item in
            MealItem(
                slot: slot,
                name: item.name,
                grams: item.grams,
                kcal: item.kcal,
                p: item.p,
                c: item.c,
                f: item.f,
                foodID: item.foodID
            )
        }
        updateDay(key) { $0.meals.append(contentsOf: items) }
    }

    func removeCombo(id: String) {
        data.combos.removeAll { $0.id == id }
        save()
    }

    /// 删除自定义食物（收藏/最近里也一并清掉）
    func removeFood(id: String) {
        data.foods.removeAll { $0.id == id }
        data.favorites.removeAll { $0 == id }
        data.recent.removeAll { $0 == id }
        save()
    }

    func addFood(_ food: Food) {
        data.foods.insert(food, at: 0)
        save()
    }

    // MARK: - 身体

    func setWater(_ ml: Int) {
        updateDay(todayKey) { $0.water = max(0, ml) }
    }

    func logBody(weight: Double?, bodyFat: Double?, key: String? = nil) {
        let target = key ?? todayKey
        updateDay(target) { log in
            if let weight, weight > 0 {
                log.weight = (weight * 10).rounded() / 10
            }
            if let bodyFat, bodyFat > 0 {
                log.bodyFat = (bodyFat * 10).rounded() / 10
            }
        }
        if let weight, weight > 0 {
            data.profile.weight = (weight * 10).rounded() / 10
            save()
        }
    }

    // MARK: - 训练

    func startSession(template: WorkoutTemplate) {
        let exercises = template.exercises.map { exercise in
            SessionExercise(
                name: exercise.name,
                targetSets: exercise.sets,
                targetReps: exercise.reps,
                sets: (0..<max(1, exercise.sets)).map { _ in
                    SessionSet(weight: exercise.weight, reps: Double(exercise.reps))
                }
            )
        }
        data.session = WorkoutSession(name: template.name, templateID: template.id, exercises: exercises)
        presentSession = true
        save()
    }

    func startFreeSession() {
        data.session = WorkoutSession(name: "自由训练", templateID: nil, exercises: [])
        presentSession = true
        save()
    }

    func updateSession(_ body: (inout WorkoutSession) -> Void) {
        guard var session = data.session else { return }
        body(&session)
        data.session = session
        save()
    }

    func addExerciseToSession(name: String, sets: Int, reps: Int) {
        updateSession { session in
            session.exercises.append(
                SessionExercise(
                    name: name,
                    targetSets: sets,
                    targetReps: reps,
                    sets: (0..<max(1, sets)).map { _ in SessionSet(weight: 0, reps: Double(reps)) }
                )
            )
        }
    }

    func finishSession() -> Workout? {
        guard let session = data.session else { return nil }
        let sets = session.exercises.flatMap { exercise in
            exercise.sets.filter { $0.done }.map {
                LoggedSet(exercise: exercise.name, weight: $0.weight, reps: $0.reps, done: true)
            }
        }
        let workout = Workout(
            name: session.name,
            templateID: session.templateID,
            start: session.start,
            end: Date().timeIntervalSince1970 * 1000,
            sets: sets
        )
        updateDay(todayKey) { $0.workouts.append(workout) }
        data.session = nil
        save()
        return workout
    }

    func cancelSession() {
        data.session = nil
        presentSession = false
        save()
    }

    struct DeletedWorkout {
        var workout: Workout
        var key: String
    }

    /// 最近删除的训练，供「撤销」用（8 秒后自动清空）
    private(set) var deletedWorkout: DeletedWorkout?
    private var undoTimer: Task<Void, Never>?

    /// 删除某天的某条训练记录（保留撤销缓冲）
    func removeWorkout(id: String, key: String) {
        if let workout = data.days[key]?.workouts.first(where: { $0.id == id }) {
            deletedWorkout = DeletedWorkout(workout: workout, key: key)
            undoTimer?.cancel()
            undoTimer = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                guard !Task.isCancelled else { return }
                self?.deletedWorkout = nil
            }
        }
        updateDay(key) { $0.workouts.removeAll { $0.id == id } }
    }

    func undoRemoveWorkout() {
        guard let deleted = deletedWorkout else { return }
        updateDay(deleted.key) { $0.workouts.append(deleted.workout) }
        deletedWorkout = nil
        undoTimer?.cancel()
    }

    /// 找某动作「上一次」的表现（在给定日期之前最近的一次）
    func lastPerformance(exercise: String, before key: String) -> (date: String, sets: Int, weight: Double, reps: Double)? {
        for offset in 1...120 {
            let dayKey = Fmt.addDays(key, -offset)
            guard let log = data.days[dayKey] else { continue }
            for workout in log.workouts.reversed() {
                let matched = workout.sets.filter {
                    $0.done && $0.exercise.trimmingCharacters(in: .whitespaces) == exercise.trimmingCharacters(in: .whitespaces)
                }
                guard !matched.isEmpty else { continue }
                let best = matched.max { $0.weight < $1.weight } ?? matched[0]
                return (dayKey, matched.count, best.weight, best.reps)
            }
        }
        return nil
    }

    func saveTemplate(_ template: WorkoutTemplate) {
        if let index = data.templates.firstIndex(where: { $0.id == template.id }) {
            data.templates[index] = template
        } else {
            data.templates.append(template)
        }
        save()
    }

    func deleteTemplate(id: String) {
        data.templates.removeAll { $0.id == id }
        save()
    }

    // MARK: - 设置

    func setGoals(_ goals: Goals) {
        data.goals = goals
        save()
    }

    func updateSettings(_ body: (inout AppSettings) -> Void) {
        body(&data.settings)
        save()
    }

    // MARK: - 备份

    func exportJSON() -> String {
        let copy = data
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let raw = try? encoder.encode(copy), let text = String(data: raw, encoding: .utf8) else {
            return "{}"
        }
        return text
    }

    func exportFileURL() -> URL? {
        let name = "fitlog-\(Fmt.key().replacingOccurrences(of: "-", with: "")).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try exportJSON().data(using: .utf8)?.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func importJSON(_ text: String) throws {
        guard let raw = text.data(using: .utf8) else { throw ImportError.badFile }
        var incoming: AppData
        if let envelope = try? JSONDecoder().decode(BackupEnvelope.self, from: raw), let wrapped = envelope.data {
            incoming = wrapped
        } else if let direct = try? JSONDecoder().decode(AppData.self, from: raw) {
            incoming = direct
        } else {
            throw ImportError.badFile
        }
        data = incoming
        save()
    }

    enum ImportError: LocalizedError {
        case badFile
        var errorDescription: String? { "备份文件格式不正确" }
    }

    struct BackupEnvelope: Decodable {
        var data: AppData?
        var days: [String: DayLog]?

        enum CodingKeys: String, CodingKey { case data, days }

        init(from decoder: Decoder) throws {
            let box = try decoder.container(keyedBy: CodingKeys.self)
            data = try box.decodeIfPresent(AppData.self, forKey: .data)
            days = try box.decodeIfPresent([String: DayLog].self, forKey: .days)
        }
    }

    func eraseAll() {
        data = AppData()
        save()
    }
}

// MARK: - 本地提醒

enum Reminders {
    static let mealID = "fitlog.reminder.meals"
    static let weightID = "fitlog.reminder.weight"

    static func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
                continuation.resume(returning: granted)
            }
        }
    }

    static func schedule(id: String, title: String, body: String, minutesFromMidnight: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        var components = DateComponents()
        components.hour = (minutesFromMidnight / 60) % 24
        components.minute = minutesFromMidnight % 60
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    static func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    /// 按当前设置重新安排（App 启动 / 改设置后调用）
    static func sync(meals: Bool, mealMinutes: Int, weight: Bool, weightMinutes: Int) {
        if meals {
            schedule(id: mealID, title: "今天还没记完饮食吧？", body: "花 30 秒记一下晚餐，蛋白质和目标才看得出趋势。", minutesFromMidnight: mealMinutes)
        } else {
            cancel(id: mealID)
        }
        if weight {
            schedule(id: weightID, title: "起床后称个体重", body: "空腹称重，记一笔，7 天平均值比单日更准。", minutesFromMidnight: weightMinutes)
        } else {
            cancel(id: weightID)
        }
    }
}
