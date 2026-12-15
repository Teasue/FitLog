import Foundation

// MARK: - 餐段

enum MealSlot: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: return "早餐"
        case .lunch: return "午餐"
        case .dinner: return "晚餐"
        case .snack: return "加餐"
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.fill"
        case .snack: return "leaf.fill"
        }
    }

    var hint: String {
        switch self {
        case .breakfast: return "07:00 – 09:00"
        case .lunch: return "11:30 – 13:30"
        case .dinner: return "17:30 – 19:30"
        case .snack: return "训练前后"
        }
    }
}

// MARK: - 食物

struct Food: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var kcal: Double
    var p: Double
    var c: Double
    var f: Double
    var base: Double
    var serving: String?
    var grams: Double
    var isCustom: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, kcal, p, c, f, base, serving, grams, isCustom
    }

    init(
        name: String,
        kcal: Double,
        p: Double,
        c: Double,
        f: Double,
        serving: String? = nil,
        grams: Double = 100,
        base: Double = 100,
        isCustom: Bool = false
    ) {
        self.id = UUID().uuidString
        self.name = name
        self.kcal = kcal
        self.p = p
        self.c = c
        self.f = f
        self.base = base > 0 ? base : 100
        self.serving = serving
        self.grams = grams
        self.isCustom = isCustom
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? ""
        kcal = try box.decodeIfPresent(Double.self, forKey: .kcal) ?? 0
        p = try box.decodeIfPresent(Double.self, forKey: .p) ?? 0
        c = try box.decodeIfPresent(Double.self, forKey: .c) ?? 0
        f = try box.decodeIfPresent(Double.self, forKey: .f) ?? 0
        base = try box.decodeIfPresent(Double.self, forKey: .base) ?? 100
        serving = try box.decodeIfPresent(String.self, forKey: .serving)
        grams = try box.decodeIfPresent(Double.self, forKey: .grams) ?? 100
        isCustom = try box.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
    }

    /// 按「基准重量 base」换算到实际克数
    func nutrition(grams: Double) -> (kcal: Double, p: Double, c: Double, f: Double) {
        let unit = base > 0 ? base : 100
        let k = grams / unit
        return (kcal * k, p * k, c * k, f * k)
    }

    /// 「每 30g」这种说明文字
    var baseLabel: String { "每 \(Fmt.num(base, 0))g" }

    var servingGrams: Double { serving != nil ? grams : 100 }
}

// MARK: - 饮食记录

struct MealItem: Identifiable, Codable, Hashable {
    var id: String
    var slot: MealSlot
    var name: String
    var grams: Double
    var kcal: Double
    var p: Double
    var c: Double
    var f: Double
    var foodID: String?
    var time: Double

    enum CodingKeys: String, CodingKey {
        case id, slot, name, grams, kcal, p, c, f, time
        case foodID = "foodId"
    }

    init(
        slot: MealSlot,
        name: String,
        grams: Double,
        kcal: Double,
        p: Double,
        c: Double,
        f: Double,
        foodID: String?
    ) {
        self.id = UUID().uuidString
        self.slot = slot
        self.name = name
        self.grams = grams
        self.kcal = kcal
        self.p = p
        self.c = c
        self.f = f
        self.foodID = foodID
        self.time = Date().timeIntervalSince1970 * 1000
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        slot = (try? box.decode(MealSlot.self, forKey: .slot)) ?? .snack
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? ""
        grams = try box.decodeIfPresent(Double.self, forKey: .grams) ?? 0
        kcal = try box.decodeIfPresent(Double.self, forKey: .kcal) ?? 0
        p = try box.decodeIfPresent(Double.self, forKey: .p) ?? 0
        c = try box.decodeIfPresent(Double.self, forKey: .c) ?? 0
        f = try box.decodeIfPresent(Double.self, forKey: .f) ?? 0
        foodID = try box.decodeIfPresent(String.self, forKey: .foodID)
        time = try box.decodeIfPresent(Double.self, forKey: .time) ?? Date().timeIntervalSince1970 * 1000
    }
}

// MARK: - 常用组合

/// 组合里的一项食物（存快照，之后改食物库不影响历史组合）
struct ComboItem: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var grams: Double
    var kcal: Double
    var p: Double
    var c: Double
    var f: Double
    var foodID: String?

    enum CodingKeys: String, CodingKey {
        case id, name, grams, kcal, p, c, f
        case foodID = "foodId"
    }

    init(name: String, grams: Double, kcal: Double, p: Double, c: Double, f: Double, foodID: String? = nil) {
        self.id = UUID().uuidString
        self.name = name
        self.grams = grams
        self.kcal = kcal
        self.p = p
        self.c = c
        self.f = f
        self.foodID = foodID
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? ""
        grams = try box.decodeIfPresent(Double.self, forKey: .grams) ?? 0
        kcal = try box.decodeIfPresent(Double.self, forKey: .kcal) ?? 0
        p = try box.decodeIfPresent(Double.self, forKey: .p) ?? 0
        c = try box.decodeIfPresent(Double.self, forKey: .c) ?? 0
        f = try box.decodeIfPresent(Double.self, forKey: .f) ?? 0
        foodID = try box.decodeIfPresent(String.self, forKey: .foodID)
    }
}

/// 常吃的一整餐，比如「我的早餐：燕麦+鸡蛋+牛奶」
struct MealCombo: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var items: [ComboItem]

    enum CodingKeys: String, CodingKey { case id, name, items }

    init(name: String, items: [ComboItem]) {
        self.id = UUID().uuidString
        self.name = name
        self.items = items
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? "组合"
        items = try box.decodeIfPresent([ComboItem].self, forKey: .items) ?? []
    }

    var kcal: Double { items.reduce(0) { $0 + $1.kcal } }
    var protein: Double { items.reduce(0) { $0 + $1.p } }
}

// MARK: - 训练

struct LoggedSet: Identifiable, Codable, Hashable {
    var id: String
    var exercise: String
    var weight: Double
    var reps: Double
    var done: Bool

    enum CodingKeys: String, CodingKey { case id, exercise, weight, reps, done }

    init(exercise: String, weight: Double, reps: Double, done: Bool = true) {
        self.id = UUID().uuidString
        self.exercise = exercise
        self.weight = weight
        self.reps = reps
        self.done = done
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        exercise = try box.decodeIfPresent(String.self, forKey: .exercise) ?? ""
        weight = try box.decodeIfPresent(Double.self, forKey: .weight) ?? 0
        reps = try box.decodeIfPresent(Double.self, forKey: .reps) ?? 0
        done = try box.decodeIfPresent(Bool.self, forKey: .done) ?? true
    }

    var volume: Double { done ? weight * reps : 0 }
}

struct Workout: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var templateID: String?
    var start: Double
    var end: Double
    var sets: [LoggedSet]
    /// 活动消耗（kcal），从截图识别或手动填写；组数训练一般留空
    var energyKcal: Double?
    /// 记录来源：nil = App 内训练，其他如 "截图导入"
    var source: String?

    enum CodingKeys: String, CodingKey {
        case id, name, start, end, sets, energyKcal, source
        case templateID = "templateId"
    }

    init(
        name: String,
        templateID: String?,
        start: Double,
        end: Double,
        sets: [LoggedSet],
        energyKcal: Double? = nil,
        source: String? = nil
    ) {
        self.id = UUID().uuidString
        self.name = name
        self.templateID = templateID
        self.start = start
        self.end = end
        self.sets = sets
        self.energyKcal = energyKcal
        self.source = source
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? "训练"
        templateID = try box.decodeIfPresent(String.self, forKey: .templateID)
        start = try box.decodeIfPresent(Double.self, forKey: .start) ?? 0
        end = try box.decodeIfPresent(Double.self, forKey: .end) ?? 0
        sets = try box.decodeIfPresent([LoggedSet].self, forKey: .sets) ?? []
        energyKcal = try box.decodeIfPresent(Double.self, forKey: .energyKcal)
        source = try box.decodeIfPresent(String.self, forKey: .source)
    }

    var date: Date { Date(timeIntervalSince1970: start / 1000) }
    var duration: TimeInterval { max(0, (end - start) / 1000) }
    var volume: Double { sets.reduce(0) { $0 + $1.volume } }
    var doneCount: Int { sets.filter { $0.done }.count }
}

struct TemplateExercise: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var sets: Int
    var reps: Int
    var weight: Double

    enum CodingKeys: String, CodingKey { case id, name, sets, reps, weight }

    init(name: String, sets: Int, reps: Int, weight: Double) {
        self.id = UUID().uuidString
        self.name = name
        self.sets = sets
        self.reps = reps
        self.weight = weight
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? ""
        sets = try box.decodeIfPresent(Int.self, forKey: .sets) ?? 3
        reps = try box.decodeIfPresent(Int.self, forKey: .reps) ?? 8
        weight = try box.decodeIfPresent(Double.self, forKey: .weight) ?? 0
    }
}

struct WorkoutTemplate: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var note: String
    var exercises: [TemplateExercise]

    enum CodingKeys: String, CodingKey { case id, name, note, exercises }

    init(name: String, note: String, exercises: [TemplateExercise]) {
        self.id = UUID().uuidString
        self.name = name
        self.note = note
        self.exercises = exercises
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        id = try box.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? "模板"
        note = try box.decodeIfPresent(String.self, forKey: .note) ?? ""
        exercises = try box.decodeIfPresent([TemplateExercise].self, forKey: .exercises) ?? []
    }
}

// MARK: - 进行中的训练

struct SessionSet: Identifiable, Codable, Hashable {
    var id: String
    var weight: Double
    var reps: Double
    var done: Bool

    init(weight: Double, reps: Double, done: Bool = false) {
        self.id = UUID().uuidString
        self.weight = weight
        self.reps = reps
        self.done = done
    }
}

struct SessionExercise: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var targetSets: Int
    var targetReps: Int
    var sets: [SessionSet]

    init(name: String, targetSets: Int, targetReps: Int, sets: [SessionSet]) {
        self.id = UUID().uuidString
        self.name = name
        self.targetSets = targetSets
        self.targetReps = targetReps
        self.sets = sets
    }

    var doneCount: Int { sets.filter { $0.done }.count }
    var volume: Double { sets.filter { $0.done }.reduce(0) { $0 + $1.weight * $1.reps } }
}

struct WorkoutSession: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var templateID: String?
    var start: Double
    var exercises: [SessionExercise]

    init(name: String, templateID: String?, exercises: [SessionExercise]) {
        self.id = UUID().uuidString
        self.name = name
        self.templateID = templateID
        self.start = Date().timeIntervalSince1970 * 1000
        self.exercises = exercises
    }

    var startDate: Date { Date(timeIntervalSince1970: start / 1000) }
    var doneSets: Int { exercises.reduce(0) { $0 + $1.doneCount } }
    var totalSets: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    var volume: Double { exercises.reduce(0) { $0 + $1.volume } }
}

// MARK: - 当日记录

struct DayLog: Codable, Hashable {
    var meals: [MealItem]
    var workouts: [Workout]
    var water: Int
    var weight: Double?
    var bodyFat: Double?

    init(meals: [MealItem] = [], workouts: [Workout] = [], water: Int = 0, weight: Double? = nil, bodyFat: Double? = nil) {
        self.meals = meals
        self.workouts = workouts
        self.water = water
        self.weight = weight
        self.bodyFat = bodyFat
    }

    enum CodingKeys: String, CodingKey { case meals, workouts, water, weight, bodyFat }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        meals = try box.decodeIfPresent([MealItem].self, forKey: .meals) ?? []
        workouts = try box.decodeIfPresent([Workout].self, forKey: .workouts) ?? []
        water = try box.decodeIfPresent(Int.self, forKey: .water) ?? 0
        weight = try box.decodeIfPresent(Double.self, forKey: .weight)
        bodyFat = try box.decodeIfPresent(Double.self, forKey: .bodyFat)
    }

    var hasContent: Bool {
        !meals.isEmpty || !workouts.isEmpty || water > 0 || (weight ?? 0) > 0
    }

    var kcal: Double { meals.reduce(0) { $0 + $1.kcal } }
    var protein: Double { meals.reduce(0) { $0 + $1.p } }
    var carbs: Double { meals.reduce(0) { $0 + $1.c } }
    var fat: Double { meals.reduce(0) { $0 + $1.f } }
    var volume: Double { workouts.reduce(0) { $0 + $1.volume } }
}

// MARK: - 资料与目标

struct Profile: Codable, Hashable {
    var name: String = ""
    var sex: String = "male"
    var age: Int = 28
    var height: Double = 175
    var weight: Double = 70
    var targetWeight: Double = 65
    var activity: String = "moderate"

    enum CodingKeys: String, CodingKey { case name, sex, age, height, weight, targetWeight, activity }

    init() {}

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        name = try box.decodeIfPresent(String.self, forKey: .name) ?? ""
        sex = try box.decodeIfPresent(String.self, forKey: .sex) ?? "male"
        age = try box.decodeIfPresent(Int.self, forKey: .age) ?? 28
        height = try box.decodeIfPresent(Double.self, forKey: .height) ?? 175
        weight = try box.decodeIfPresent(Double.self, forKey: .weight) ?? 70
        targetWeight = try box.decodeIfPresent(Double.self, forKey: .targetWeight) ?? 65
        activity = try box.decodeIfPresent(String.self, forKey: .activity) ?? "moderate"
    }
}

struct Goals: Codable, Hashable {
    var kcal: Double = 2200
    var protein: Double = 150
    var carbs: Double = 230
    var fat: Double = 70
    var water: Int = 2500
    var workoutsPerWeek: Int = 4

    enum CodingKeys: String, CodingKey { case kcal, protein, carbs, fat, water, workoutsPerWeek }

    init() {}

    init(kcal: Double, protein: Double, carbs: Double, fat: Double, water: Int, workoutsPerWeek: Int) {
        self.kcal = kcal
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.water = water
        self.workoutsPerWeek = workoutsPerWeek
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        kcal = try box.decodeIfPresent(Double.self, forKey: .kcal) ?? 2200
        protein = try box.decodeIfPresent(Double.self, forKey: .protein) ?? 150
        carbs = try box.decodeIfPresent(Double.self, forKey: .carbs) ?? 230
        fat = try box.decodeIfPresent(Double.self, forKey: .fat) ?? 70
        water = try box.decodeIfPresent(Int.self, forKey: .water) ?? 2500
        workoutsPerWeek = try box.decodeIfPresent(Int.self, forKey: .workoutsPerWeek) ?? 4
    }
}

// MARK: - 设置

enum ThemeMode: String, Codable, CaseIterable, Identifiable {
    case auto, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .auto: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
}

struct AppSettings: Codable, Hashable {
    var theme: ThemeMode = .auto
    var restSeconds: Int = 90
    /// 训练消耗回填到当日额度的比例：0 = 不回填，0.5 = 吃回一半（默认），1 = 全额
    var workoutCredit: Double = 0.5
    /// 记录饮食提醒
    var remindMeals: Bool = false
    /// 提醒时间，从 0 点起的分钟数
    var mealReminderMinutes: Int = 20 * 60 + 30
    /// 称体重提醒
    var remindWeight: Bool = false
    var weightReminderMinutes: Int = 7 * 60 + 30

    enum CodingKeys: String, CodingKey {
        case theme, restSeconds, workoutCredit
        case remindMeals, mealReminderMinutes, remindWeight, weightReminderMinutes
    }

    init() {}

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        theme = (try? box.decode(ThemeMode.self, forKey: .theme)) ?? .auto
        restSeconds = try box.decodeIfPresent(Int.self, forKey: .restSeconds) ?? 90
        workoutCredit = try box.decodeIfPresent(Double.self, forKey: .workoutCredit) ?? 0.5
        remindMeals = try box.decodeIfPresent(Bool.self, forKey: .remindMeals) ?? false
        mealReminderMinutes = try box.decodeIfPresent(Int.self, forKey: .mealReminderMinutes) ?? (20 * 60 + 30)
        remindWeight = try box.decodeIfPresent(Bool.self, forKey: .remindWeight) ?? false
        weightReminderMinutes = try box.decodeIfPresent(Int.self, forKey: .weightReminderMinutes) ?? (7 * 60 + 30)
    }
}

// MARK: - 全部数据

struct AppData: Codable {
    var version: Int = 1
    var profile: Profile = Profile()
    var goals: Goals = Goals()
    var foods: [Food] = SeedData.foods
    var favorites: [String] = []
    var recent: [String] = []
    var combos: [MealCombo] = []
    var templates: [WorkoutTemplate] = SeedData.templates
    var days: [String: DayLog] = [:]
    var session: WorkoutSession?
    var settings: AppSettings = AppSettings()

    init() {}

    enum CodingKeys: String, CodingKey {
        case version, profile, goals, foods, favorites, recent, combos, templates, days, session, settings
    }

    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        version = try box.decodeIfPresent(Int.self, forKey: .version) ?? 1
        profile = try box.decodeIfPresent(Profile.self, forKey: .profile) ?? Profile()
        goals = try box.decodeIfPresent(Goals.self, forKey: .goals) ?? Goals()
        let loadedFoods = try box.decodeIfPresent([Food].self, forKey: .foods) ?? []
        if loadedFoods.isEmpty {
            foods = SeedData.foods
        } else {
            // 老用户升级：把种子库新增的食物按名字合并进来（不会覆盖用户改过的/自定义的）
            var merged = loadedFoods
            let known = Set(merged.map { $0.name })
            for food in SeedData.foods where !known.contains(food.name) {
                merged.append(food)
            }
            foods = merged
        }
        favorites = try box.decodeIfPresent([String].self, forKey: .favorites) ?? []
        recent = try box.decodeIfPresent([String].self, forKey: .recent) ?? []
        combos = try box.decodeIfPresent([MealCombo].self, forKey: .combos) ?? []
        let loadedTemplates = try box.decodeIfPresent([WorkoutTemplate].self, forKey: .templates) ?? []
        templates = loadedTemplates.isEmpty ? SeedData.templates : loadedTemplates
        days = try box.decodeIfPresent([String: DayLog].self, forKey: .days) ?? [:]
        session = try box.decodeIfPresent(WorkoutSession.self, forKey: .session)
        settings = try box.decodeIfPresent(AppSettings.self, forKey: .settings) ?? AppSettings()
    }
}

// MARK: - 训练截图识别

/// 从训练截图的 OCR 文字里抽取信息。纯 Foundation，方便单独做单元测试。
struct WorkoutScan {
    var name: String?
    var duration: TimeInterval?
    var energyKcal: Double?
    var date: Date?
    var rawLines: [String] = []

    private static let activityWords = [
        "跑步", "户外跑", "室内跑", "步行", "健走", "徒步", "骑行", "单车", "骑车", "游泳",
        "力量训练", "力量", "HIIT", "高强度间歇", "瑜伽", "普拉提", "拉伸", "跳绳",
        "椭圆机", "划船", "爬楼", "爬山", "篮球", "足球", "羽毛球", "乒乓球", "网球",
        "健身", "训练", "核心训练", "滑雪", "滑冰", "拳击", "舞蹈", "太极", "有氧", "力量训练",
        // 英文界面（Apple 健身切换成英文时）
        "strength training", "functional strength", "traditional strength", "core training",
        "running", "run", "walking", "walk", "cycling", "swimming", "swim", "yoga", "hiit",
        "elliptical", "rowing", "hiking", "stair", "pilates", "dance", "boxing",
        "basketball", "soccer", "football", "tennis", "badminton", "skiing", "snowboarding",
        "cardio", "cross training", "mind and body", "high intensity",
    ]

    static func parse(lines: [String]) -> WorkoutScan {
        var scan = WorkoutScan()
        scan.rawLines = lines
        let joined = lines.joined(separator: "\n")
        let text = joined.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? joined

        scan.duration = findDuration(in: text)
        scan.energyKcal = findEnergy(in: text)
        scan.date = findDate(in: text)
        scan.name = findName(lines: lines)
        return scan
    }

    // MARK: 具体规则

    private static func findDuration(in text: String) -> TimeInterval? {
        if let g = groups(#"(\d{1,2})\s*[:：]\s*(\d{2})\s*[:：]\s*(\d{2})"#, in: text),
           let h = Double(g[1]), let m = Double(g[2]), let s = Double(g[3]) {
            return h * 3600 + m * 60 + s
        }
        if let g = groups(#"(\d+(?:\.\d+)?)\s*(?:个)?(?:小时|h)"#, in: text), let h = Double(g[1]) {
            return h * 3600
        }
        if let g = groups(#"(\d+)\s*(?:分钟|分|min)"#, in: text), let m = Double(g[1]) {
            return m * 60
        }
        // 12:34 这种，按「分:秒」处理（截图上常见）
        if let g = groups(#"(\d{1,3})\s*[:：]\s*(\d{2})"#, in: text),
           let m = Double(g[1]), let s = Double(g[2]), s < 60 {
            return m * 60 + s
        }
        return nil
    }

    private static func findEnergy(in text: String) -> Double? {
        guard let regex = try? NSRegularExpression(
            pattern: #"(\d+(?:\.\d+)?)\s*(?:千卡|大卡|kcal|卡路里|cal)"#,
            options: [.caseInsensitive]
        ) else { return nil }
        let ns = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
        var fallback: Double?
        for match in matches {
            let value = Double(ns.substring(with: match.range(at: 1))) ?? 0
            guard value > 0 else { continue }
            if fallback == nil { fallback = value }
            // 「消耗 / 活动 / 总」这类词更可信
            let start = max(0, match.range.location - 12)
            let context = ns.substring(with: NSRange(location: start, length: match.range.location - start))
            let lower = context.lowercased()
            let positive = context.contains("消耗") || context.contains("活动") || context.contains("能量")
                || lower.contains("active") || lower.contains("move")
            let negative = context.contains("总") || lower.contains("total")
            if positive && !negative { return value }
        }
        return fallback
    }

    private static func findDate(in text: String) -> Date? {
        let calendar = Calendar.current
        let now = Date()
        if text.contains("今天") { return now }
        if text.contains("昨天") { return calendar.date(byAdding: .day, value: -1, to: now) }

        if let g = groups(#"(\d{4})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*日"#, in: text),
           let y = Int(g[1]), let m = Int(g[2]), let d = Int(g[3]) {
            return calendar.date(from: DateComponents(year: y, month: m, day: d))
        }
        if let g = groups(#"(\d{1,2})\s*月\s*(\d{1,2})\s*日"#, in: text),
           let m = Int(g[1]), let d = Int(g[2]) {
            return calendar.date(from: DateComponents(
                year: calendar.component(.year, from: now), month: m, day: d))
        }
        if let g = groups(#"(\d{4})\s*-\s*(\d{1,2})\s*-\s*(\d{1,2})"#, in: text),
           let y = Int(g[1]), let m = Int(g[2]), let d = Int(g[3]) {
            return calendar.date(from: DateComponents(year: y, month: m, day: d))
        }
        // December 8, 2026  /  Dec 8 2026
        if let g = groups(#"([A-Za-z]{3,9})\.?\s+(\d{1,2}),?\s+(\d{4})"#, in: text),
           let month = monthNumber(g[1]), let day = Int(g[2]), let year = Int(g[3]) {
            return calendar.date(from: DateComponents(year: year, month: month, day: day))
        }
        // 8 December 2026
        if let g = groups(#"(\d{1,2})\s+([A-Za-z]{3,9})\.?\s+(\d{4})"#, in: text),
           let day = Int(g[1]), let month = monthNumber(g[2]), let year = Int(g[3]) {
            return calendar.date(from: DateComponents(year: year, month: month, day: day))
        }
        if let g = groups(#"(\d{1,2})\s*/\s*(\d{1,2})"#, in: text),
           let m = Int(g[1]), let d = Int(g[2]), (1...12).contains(m), (1...31).contains(d) {
            return calendar.date(from: DateComponents(
                year: calendar.component(.year, from: now), month: m, day: d))
        }
        return nil
    }

    /// App 名 / 栏目名，容易被误当成训练名
    private static let genericWords: Set<String> = ["健身", "训练", "运动", "健康", "运动记录", "记录", "摘要", "今日",
                                                    "workout", "workouts", "fitness", "summary", "details"]

    /// 常见修饰词，OCR 常把它和运动名拆成两行
    private static let namePrefixWords: Set<String> = [
        "traditional", "functional", "indoor", "outdoor", "high intensity", "cross", "mixed", "core",
    ]

    private static func monthNumber(_ name: String) -> Int? {
        let key = String(name.lowercased().prefix(3))
        let table: [String: Int] = [
            "jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6,
            "jul": 7, "aug": 8, "sep": 9, "oct": 10, "nov": 11, "dec": 12,
        ]
        return table[key]
    }

    private static func findName(lines: [String]) -> String? {
        let cleaned = lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // 带运动关键词的行里挑「最具体」的：越长越像训练名，栏目名/地点行扣分
        var bestIndex = -1
        var bestScore = 0
        for (index, line) in cleaned.enumerated() where line.count <= 40 {
            let lower = line.lowercased()
            guard activityWords.contains(where: { lower.contains($0) }) else { continue }
            var score = line.count
            if genericWords.contains(line) { score -= 10 }
            if line.contains(",") { score -= 8 }          // "Shenzhen, Guangdong" 这类地点行
            if score > bestScore {
                bestScore = score
                bestIndex = index
            }
        }
        if bestIndex >= 0, bestScore > 0 {
            var name = cleaned[bestIndex]
            // "Traditional" / "Strength Training" 被 OCR 拆成两行时拼回去
            if bestIndex > 0 {
                let previous = cleaned[bestIndex - 1].lowercased()
                if namePrefixWords.contains(previous) {
                    name = cleaned[bestIndex - 1] + " " + name
                }
            }
            return name
        }
        // 退而求其次：第一行像名字的
        for line in cleaned where line.count >= 2 && line.count <= 20 {
            let digits = line.filter { $0.isNumber }.count
            if digits * 2 < line.count { return line }
        }
        return nil
    }

    private static func groups(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (0..<match.numberOfRanges).map { index in
            let range = match.range(at: index)
            return range.location == NSNotFound ? "" : ns.substring(with: range)
        }
    }
}

// MARK: - 营养成分表识别

/// 从「营养成分表」截图的 OCR 文字里抽 4 个数字。纯 Foundation，可单测。
struct NutritionLabelScan {
    var kcal: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?
    /// 这组数字对应的克数（包装上「每100克」/「每份30克」）
    var base: Double = 100
    var rawLines: [String] = []

    static func parse(lines: [String]) -> NutritionLabelScan {
        var scan = NutritionLabelScan()
        scan.rawLines = lines
        let joined = lines.joined(separator: "\n")
        let text = joined.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? joined

        scan.kcal = findEnergy(text)
        scan.protein = findNumber(text, keywords: ["蛋白质", "蛋白", "protein"])
        scan.fat = findNumber(text, keywords: ["脂肪", "fat"])
        scan.carbs = findNumber(text, keywords: ["碳水化合物", "碳水", "carbohydrate", "carbs", "carb"])
        scan.base = findBase(lines: lines) ?? 100
        return scan
    }

    private static func findEnergy(_ text: String) -> Double? {
        // 千焦要换算：1 kcal = 4.184 kJ
        if let g = groups(#"(?:能量|热量|energy)\D{0,6}(\d+(?:\.\d+)?)\s*(千焦|kj|千卡|kcal|大卡)"#, in: text),
           let value = Double(g[1]) {
            let unit = g[2].lowercased()
            let isKJ = unit.contains("焦") || unit.contains("kj")
            return (isKJ ? value / 4.184 : value).rounded()
        }
        if let g = groups(#"(\d+(?:\.\d+)?)\s*(?:千卡|kcal|大卡)"#, in: text), let value = Double(g[1]) {
            return value.rounded()
        }
        if let g = groups(#"(\d+(?:\.\d+)?)\s*(?:千焦|kj)"#, in: text), let value = Double(g[1]) {
            return (value / 4.184).rounded()
        }
        return nil
    }

    private static func findNumber(_ text: String, keywords: [String]) -> Double? {
        for keyword in keywords {
            let pattern = keyword + #"\D{0,8}(\d+(?:\.\d+)?)"#
            if let g = groups(pattern, in: text), let value = Double(g[1]) { return value }
        }
        return nil
    }

    private static func findBase(lines: [String]) -> Double? {
        let joined = lines.joined(separator: " ")
        let text = joined.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? joined
        // 「每份 30g」「每 100 克」「每100毫升」
        if let g = groups(#"每\s*份?\s*(\d+(?:\.\d+)?)\s*(?:克|g|毫升|ml)"#, in: text), let value = Double(g[1]), value > 0 {
            return value
        }
        return nil
    }

    private static func groups(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (0..<match.numberOfRanges).map { index in
            let range = match.range(at: index)
            return range.location == NSNotFound ? "" : ns.substring(with: range)
        }
    }
}
