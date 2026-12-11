import Foundation

enum SeedData {
    static let foods: [Food] = [
        // 主食
        Food(name: "米饭", kcal: 116, p: 2.6, c: 25.9, f: 0.3, serving: "1 碗", grams: 200),
        Food(name: "糙米饭", kcal: 111, p: 2.6, c: 23, f: 0.9, serving: "1 碗", grams: 200),
        Food(name: "白粥", kcal: 46, p: 1.1, c: 9.9, f: 0.2, serving: "1 碗", grams: 250),
        Food(name: "全麦面包", kcal: 247, p: 9, c: 41, f: 4.2, serving: "1 片", grams: 35),
        Food(name: "燕麦片", kcal: 377, p: 15, c: 66, f: 6.7, serving: "1 份", grams: 40),
        Food(name: "红薯", kcal: 86, p: 1.6, c: 20.1, f: 0.2, serving: "1 个", grams: 200),
        Food(name: "土豆", kcal: 77, p: 2, c: 17.2, f: 0.2, serving: "1 个", grams: 150),
        Food(name: "玉米", kcal: 112, p: 4, c: 22.8, f: 1.2, serving: "1 根", grams: 180),
        Food(name: "全麦意面", kcal: 350, p: 12, c: 68, f: 2.5, serving: "1 份", grams: 80),
        Food(name: "荞麦面", kcal: 340, p: 12.6, c: 68, f: 2, serving: "1 份", grams: 80),
        Food(name: "紫薯", kcal: 82, p: 1.9, c: 17.6, f: 0.2, serving: "1 个", grams: 150),
        Food(name: "小米粥", kcal: 46, p: 1.4, c: 8.4, f: 0.7, serving: "1 碗", grams: 250),
        // 蛋白质
        Food(name: "鸡蛋", kcal: 144, p: 13.3, c: 2.8, f: 8.8, serving: "1 个", grams: 50),
        Food(name: "鸡蛋白", kcal: 60, p: 11.6, c: 3.1, f: 0.1, serving: "1 个", grams: 33),
        Food(name: "鸡胸肉（熟）", kcal: 165, p: 31, c: 0, f: 3.6, serving: "1 份", grams: 150),
        Food(name: "鸡腿肉", kcal: 181, p: 24, c: 0, f: 9.4, serving: "1 份", grams: 150),
        Food(name: "牛里脊", kcal: 143, p: 20.3, c: 1.5, f: 6.2, serving: "1 份", grams: 150),
        Food(name: "瘦牛肉", kcal: 106, p: 20.2, c: 1.2, f: 2.3, serving: "1 份", grams: 150),
        Food(name: "三文鱼", kcal: 139, p: 17.2, c: 0, f: 7.8, serving: "1 份", grams: 120),
        Food(name: "鲈鱼", kcal: 105, p: 18.6, c: 0, f: 3.4, serving: "1 份", grams: 150),
        Food(name: "虾仁", kcal: 93, p: 18.6, c: 2.8, f: 0.8, serving: "1 份", grams: 100),
        Food(name: "北豆腐", kcal: 82, p: 8.1, c: 4.2, f: 3.7, serving: "1 块", grams: 100),
        Food(name: "无糖豆浆", kcal: 31, p: 3, c: 1.2, f: 1.6, serving: "1 杯", grams: 300),
        Food(name: "牛奶", kcal: 54, p: 3, c: 3.4, f: 3.2, serving: "1 盒", grams: 250),
        Food(name: "希腊酸奶", kcal: 97, p: 9, c: 3.6, f: 5, serving: "1 盒", grams: 150),
        Food(name: "乳清蛋白粉", kcal: 400, p: 80, c: 8, f: 6, serving: "1 勺", grams: 30),
        Food(name: "芝士片", kcal: 328, p: 20, c: 3, f: 27, serving: "1 片", grams: 20),
        Food(name: "牛肉丸", kcal: 215, p: 17, c: 6, f: 13, serving: "1 份", grams: 100),
        // 蔬菜水果
        Food(name: "西兰花", kcal: 34, p: 2.8, c: 6.6, f: 0.4, serving: "1 份", grams: 150),
        Food(name: "菠菜", kcal: 24, p: 2.9, c: 3.6, f: 0.4, serving: "1 份", grams: 150),
        Food(name: "生菜", kcal: 15, p: 1.4, c: 2.9, f: 0.2, serving: "1 份", grams: 100),
        Food(name: "番茄", kcal: 20, p: 0.9, c: 4, f: 0.2, serving: "1 个", grams: 150),
        Food(name: "黄瓜", kcal: 16, p: 0.8, c: 2.9, f: 0.2, serving: "1 根", grams: 200),
        Food(name: "南瓜", kcal: 26, p: 0.7, c: 5.3, f: 0.1, serving: "1 份", grams: 150),
        Food(name: "香蕉", kcal: 89, p: 1.1, c: 22.8, f: 0.3, serving: "1 根", grams: 120),
        Food(name: "苹果", kcal: 52, p: 0.3, c: 13.8, f: 0.2, serving: "1 个", grams: 200),
        Food(name: "蓝莓", kcal: 57, p: 0.7, c: 14.5, f: 0.3, serving: "1 盒", grams: 125),
        Food(name: "牛油果", kcal: 160, p: 2, c: 7, f: 15, serving: "1 个", grams: 150),
        Food(name: "橙子", kcal: 47, p: 0.9, c: 11.8, f: 0.1, serving: "1 个", grams: 200),
        // 脂肪坚果
        Food(name: "橄榄油", kcal: 884, p: 0, c: 0, f: 100, serving: "1 勺", grams: 10),
        Food(name: "花生", kcal: 574, p: 26, c: 16, f: 49, serving: "1 小把", grams: 25),
        Food(name: "杏仁", kcal: 578, p: 21, c: 22, f: 50, serving: "1 小把", grams: 25),
        Food(name: "混合坚果", kcal: 570, p: 18, c: 20, f: 50, serving: "1 小把", grams: 25),
        Food(name: "黑巧克力", kcal: 546, p: 5, c: 61, f: 31, serving: "1 块", grams: 10),
        // 外食与其他
        Food(name: "美式咖啡", kcal: 2, p: 0, c: 0, f: 0, serving: "1 杯", grams: 350),
        Food(name: "拿铁（无糖）", kcal: 40, p: 2, c: 3, f: 2, serving: "1 杯", grams: 350),
        Food(name: "奶茶（全糖）", kcal: 90, p: 1, c: 17, f: 2.5, serving: "1 杯", grams: 500),
        Food(name: "可乐", kcal: 43, p: 0, c: 10.6, f: 0, serving: "1 罐", grams: 330),
        Food(name: "啤酒", kcal: 43, p: 0.5, c: 3.6, f: 0, serving: "1 罐", grams: 330),
        Food(name: "炸鸡", kcal: 250, p: 22, c: 10, f: 14, serving: "1 份", grams: 200),
        Food(name: "汉堡", kcal: 260, p: 13, c: 28, f: 10, serving: "1 个", grams: 200),
        Food(name: "披萨", kcal: 266, p: 11, c: 33, f: 10, serving: "1 块", grams: 120),
        Food(name: "薯条", kcal: 312, p: 3.4, c: 41, f: 15, serving: "1 份", grams: 120),
        Food(name: "白切鸡", kcal: 198, p: 22.6, c: 0.5, f: 11.4, serving: "1 份", grams: 150),
        Food(name: "番茄炒蛋", kcal: 110, p: 6, c: 5, f: 7.5, serving: "1 份", grams: 200),
        Food(name: "清炒时蔬", kcal: 80, p: 2, c: 5, f: 6, serving: "1 份", grams: 200),
    ]

    static let templates: [WorkoutTemplate] = [
        WorkoutTemplate(
            name: "推 · 胸肩三头",
            note: "上肢推日",
            exercises: [
                TemplateExercise(name: "杠铃卧推", sets: 4, reps: 8, weight: 40),
                TemplateExercise(name: "上斜哑铃卧推", sets: 3, reps: 10, weight: 16),
                TemplateExercise(name: "坐姿推肩", sets: 3, reps: 10, weight: 20),
                TemplateExercise(name: "哑铃侧平举", sets: 3, reps: 15, weight: 6),
                TemplateExercise(name: "绳索下压", sets: 3, reps: 12, weight: 15),
            ]
        ),
        WorkoutTemplate(
            name: "拉 · 背二头",
            note: "上肢拉日",
            exercises: [
                TemplateExercise(name: "高位下拉", sets: 4, reps: 8, weight: 40),
                TemplateExercise(name: "坐姿划船", sets: 4, reps: 10, weight: 35),
                TemplateExercise(name: "单臂哑铃划船", sets: 3, reps: 12, weight: 14),
                TemplateExercise(name: "面拉", sets: 3, reps: 15, weight: 12),
                TemplateExercise(name: "哑铃弯举", sets: 3, reps: 12, weight: 8),
            ]
        ),
        WorkoutTemplate(
            name: "腿 · 下肢",
            note: "臀腿日",
            exercises: [
                TemplateExercise(name: "深蹲", sets: 4, reps: 8, weight: 50),
                TemplateExercise(name: "罗马尼亚硬拉", sets: 3, reps: 8, weight: 50),
                TemplateExercise(name: "腿举", sets: 3, reps: 12, weight: 80),
                TemplateExercise(name: "腿弯举", sets: 3, reps: 12, weight: 25),
                TemplateExercise(name: "站姿提踵", sets: 3, reps: 20, weight: 30),
            ]
        ),
        WorkoutTemplate(
            name: "有氧 · 40 分钟",
            note: "慢跑或椭圆机",
            exercises: [
                TemplateExercise(name: "慢跑", sets: 1, reps: 40, weight: 0),
                TemplateExercise(name: "拉伸放松", sets: 1, reps: 10, weight: 0),
            ]
        ),
    ]

    static let exerciseLibrary: [String] = [
        "杠铃卧推", "上斜哑铃卧推", "哑铃飞鸟", "坐姿推肩", "哑铃侧平举", "绳索下压",
        "高位下拉", "引体向上", "坐姿划船", "单臂哑铃划船", "面拉", "哑铃弯举",
        "深蹲", "前蹲", "罗马尼亚硬拉", "传统硬拉", "腿举", "腿屈伸", "腿弯举", "站姿提踵",
        "臀桥", "保加利亚分腿蹲", "平板支撑", "卷腹", "悬垂举腿",
        "慢跑", "跑步机", "椭圆机", "动感单车", "划船机", "跳绳", "拉伸放松",
    ]

    static let activityLevels: [ActivityLevel] = [
        ActivityLevel(id: "sedentary", title: "久坐少动", note: "几乎不运动", factor: 1.2),
        ActivityLevel(id: "light", title: "轻度活动", note: "每周 1–2 次", factor: 1.375),
        ActivityLevel(id: "moderate", title: "中等活动", note: "每周 3–4 次", factor: 1.55),
        ActivityLevel(id: "active", title: "高强度", note: "每周 5–6 次", factor: 1.725),
        ActivityLevel(id: "athlete", title: "运动员", note: "每天训练", factor: 1.9),
    ]
}

struct ActivityLevel: Identifiable, Hashable {
    var id: String
    var title: String
    var note: String
    var factor: Double
}
