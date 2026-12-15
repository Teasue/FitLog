# FitLog · 原生 iOS App（SwiftUI）

记录日常健身与饮食的 iPhone App：热量与三大营养素、训练逐组记录、体重体脂曲线、趋势统计。
**纯原生 SwiftUI**，不是 WebView 套壳；**零第三方依赖**，打开就能编译；**数据只存本机**，
教练分析由内置规则引擎离线计算，不联网、不上传。

<p align="center">
  <img src="screenshots/ios/01-today.png" width="24%" alt="今日" />
  <img src="screenshots/ios/02-train.png" width="24%" alt="训练" />
  <img src="screenshots/ios/03-diet.png" width="24%" alt="饮食" />
  <img src="screenshots/ios/05-stats-7d.png" width="24%" alt="统计" />
</p>

- 最低系统：**iOS 17.0**（用的 SwiftUI Observation 与 Swift Charts）
- 开发环境：**macOS + Xcode 15 或更高**（Xcode 16 / 26 都可以）
- 依赖：**零第三方库**，不需要 CocoaPods / SPM 解析，打开就能编译

> **编译状态（2026-12-07）**：已在 Xcode 27.2 + iOS 27.2 SDK 上实际编译通过
> （`BUILD SUCCEEDED`，0 error、0 代码 warning），并在 iPhone Air 模拟器上跑通
> 5 个 Tab、训练进行中页面与深色模式。界面截图见 `screenshots/ios/`。
> 真机安装也已验证。截图里是 `tools/ios-verify/demo-data.py` 生成的演示数据。

## 三步跑起来

1. **打开工程**：双击 `FitLog.xcodeproj`
2. **设置签名**：左侧选中 `FitLog` 项目 → TARGETS `FitLog` → **Signing & Capabilities**
   - 勾选 *Automatically manage signing*
   - Team 选你的 Apple ID（没有就点 *Add an Account* 登录，个人账号免费）
   - Bundle Identifier 改成你自己的，比如 `com.yourname.fitlog`（要和 Team 匹配）
3. **选择设备**：顶部设备选你的 iPhone（首次连接需在手机上「信任此电脑」，并在
   *设置 → 隐私与安全性 → 开发者模式* 打开 Developer Mode），按 **⌘R** 运行

第一次运行后，手机桌面就会出现 FitLog 图标；App 是独立安装的，拔掉数据线也能用。

> 用免费 Apple ID 签名，App 有效期 **7 天**，过期后重新 ⌘R 一次即可（数据不会丢，
> 因为数据存在 App 沙盒的 Application Support 里）。如果你有付费开发者账号，就没有这个限制。

## 功能

| 模块 | 内容 |
| --- | --- |
| 今日 | 热量圆环 + 蛋白/碳水/脂肪进度条、四个快捷记录、教练分析卡片、今日饮食与训练概览、饮水与体重速览 |
| 饮食 | 早/午/晚/加餐分开记；按克数自动换算；224 种食物库、搜索、收藏、最近；自定义食物（支持「每份 30g」基准重量、**可拍营养成分表自动填写**、长按可删除）；**只填营养数据**（外卖/聚餐不建食物库也能记）；**常用组合**一键记整餐；可补记前几天、复制前一天 |
| 训练 | 推/拉/腿/有氧模板 + 自建模板 + 自由训练；逐组记重量×次数；组间休息自动倒计时；训练总结。**每个动作显示「上次 60kg×8×3 · 试试 62.5kg」**（渐进超负荷提示）；右上角可**导入训练截图**识别名称/时长/消耗；历史记录长按或进详情可删除，删了能**撤销** |
| 身体 | 体重/体脂记录、趋势曲线与目标线、BMI；饮水 **每次 ±100ml**，也可点水杯快速跳到刻度 |
| 统计 | 近 7/30/90 天热量柱状图、宏量结构、训练次数与容量、达标天数、体重变化、**训练打卡热力图（近 10 周）**、**本周小结（可一键复制分享）** |
| 教练分析 | 内置规则引擎，完全本地计算（离线可用）：状态分、热量/蛋白/训练/饮水/体重五类洞察、下一步建议 |
| 设置 | 身体资料、每日目标（可自动计算）、训练消耗回填比例（0/50/100%）、**本地提醒（记饮食 / 称体重）**、组间休息、深色模式、JSON 导出/导入、清空数据 |

原生细节：SF Symbols 图标、系统大标题、`Form` 设置页、`presentationDetents` 半屏弹层、
`UIImpactFeedbackGenerator` 触感、`TimelineView` 休息倒计时、Swift Charts 图表、深色模式自动适配。

## 每日热量目标怎么算

**自动计算**：Mifflin-St Jeor 算 BMR → × 活动系数得 TDEE → **×0.85**（内建减脂缺口）→ 取整到 10。
蛋白 = 体重×2g，脂肪 = 热量×25%÷9，碳水 = 剩余热量÷4，饮水 = 体重×35ml。也可以手动填死数。

**训练消耗会回填额度**（设置 → 热量额度，默认吃回一半）：

```
当日额度 = 每日目标 + 训练消耗 × 比例
例：目标 2,200 + 训练 287 × 50% = 2,344 kcal
```

只统计**填了消耗热量**的训练（截图导入或手填）；App 内逐组记录没有消耗数据，按 0 处理。
「今日」圆环和「饮食」页都会显示「基础 2,200 ＋ 训练回填 144」，周统计仍按固定目标做趋势对比（避免忽高忽低）。

## 常用组合（一整餐一键记）

在饮食页**长按餐段标题**（早餐/午餐…）→「存为常用组合」→ 起个名字。
下次点「+」记饮食时，列表最上方就有「常用组合」，点一下整餐记录，不用一个一个加。

## 本地提醒

设置 → 提醒 → 打开「提醒记录饮食」/「提醒称体重」，选好时间即可。
纯本地通知，不联网；第一次打开会请求通知权限。

## 从截图导入训练

训练页右上角「下载」图标 → 选一张训练详情截图（Apple 健身、Keep、手表 App 都行）
→ 本机 Vision 识别出**训练名称、时长、消耗热量、日期** → 确认或手动改 → 保存。

支持中英文界面：`54 分钟 / 1:02:35 / 1.5 小时`、`321 千卡 / KCAL / 卡路里`、
`10月26日 / 2026年10月26日 / December 8, 2026` 都能认；英文名被 OCR 拆成两行（`Traditional` + `Strength Training`）
会自动拼起来；同时出现 Active / Total 热量时取 **Active**。

- 完全离线，图片不上传
- 识别结果都能改；也可以不选截图，直接手动填时长和消耗
- 导入的记录在训练历史里显示「时长 · 消耗 · 截图导入」，没有逐组数据

> 为什么不做 Apple 健康（HealthKit）直连？技术上可以，但 HealthKit capability
> **需要付费开发者账号**，个人免费签名（7 天那种）不支持，加了会装不上。等你有付费账号了我可以补上。

## 和网页版数据互通

网页版「设置 → 导出备份」得到的 JSON，可以直接在本 App「设置 → 导入备份」里导入：
两边的数据模型是同一套字段（`days / meals / workouts / goals / profile`），历史记录能完整搬过来。

App 自己的数据存在：
`Application Support/FitLog/data.json`（JSON 文件，可随时备份）。

## 项目结构

```
FitLog-iOS/
├── FitLog.xcodeproj/           Xcode 工程（含共享 Scheme）
└── FitLog/
    ├── FitLogApp.swift         入口 + 根 TabView + 训练全屏页
    ├── Models.swift            数据模型（Codable，与网页版 JSON 兼容）
    ├── AppStore.swift          状态与持久化（@Observable + 文件存储）
    ├── SeedData.swift          食物库 / 训练模板 / 动作库
    ├── Coach.swift             本地分析引擎 + 大模型调用
    ├── Fmt.swift               日期、数字、颜色、触感
    ├── Assets.xcassets/        图标（1024）与强调色
    └── UI/
        ├── Components.swift        圆环、卡片、按钮样式、Toast
        ├── TodayView.swift         今日
        ├── DietView.swift          饮食 + 体重弹层
        ├── FoodPickerSheet.swift   食物选择 / 份量 / 自定义食物
        ├── TrainView.swift         训练 + 历史 + 训练总结
        ├── SessionView.swift       训练中（组间休息）
        ├── BodyView.swift          体重曲线 / 饮水
        ├── StatsView.swift         统计
        ├── CoachSheet.swift        教练分析弹层（本地规则）
        ├── SettingsView.swift      设置
        └── TemplateEditorView.swift 模板编辑
```

## 想改点什么

- **主题色**：`Fmt.swift` 里的 `Palette.accent / accent2`
- **图表日期轴**：X 轴必须用 `Date`（`Fmt.date(key)`）。用 `String` 会变成 Swift Charts 的**分类轴**，
  标签不抽稀、30 天以上全糊在一起，而且不等距的采样（比如隔几天测一次体脂）会被排成等距
- **食物库**：`SeedData.foods`
- **训练模板**：`SeedData.templates`，或直接在 App 里新建
- **每日目标**：App 内「设置 → 每日目标」，或点「自动计算」
- **自定义食物的基准重量**：录入时填「这组营养值对应多少克」，如包装写「每份 30g：120kcal」，直接填 30，
  之后按任意克数记录都会按 30g 那一份换算

## 常见问题

| 现象 | 处理 |
| --- | --- |
| 报错 *Signing for "FitLog" requires a development team* | 去 Signing & Capabilities 选 Team；Bundle ID 加自己的前缀 |
| 真机提示 *Untrusted Developer* | 手机「设置 → 通用 → VPN 与设备管理」里信任你的 Apple ID |
| 找不到开发者模式开关 | iOS 16+ 需要手机连上 Xcode 后，在「设置 → 隐私与安全性」底部出现 |
| App 7 天后打不开 | 免费签名过期，重新在 Xcode 里 ⌘R 覆盖安装 |
| 想换图标 / 名字 | `Assets.xcassets/AppIcon`，显示名在 TARGETS → General → Display Name |

## 许可证

MIT，见 [LICENSE](LICENSE)。

---

如果想要上架 App Store，还需要：付费开发者账号、App 隐私清单（本项目不收集任何数据，声明
「不收集数据」即可）、以及 6.9"/6.5" 截图。这些可以后续再加。
