# FitLog · 交接说明（HANDOFF）

> 给下一个接手这个项目的 DSH 看：读完本文件 + `CONVERSATION.md`，就能无缝接着做。
> 最近更新：**2026-12-11**。项目只有**一个目录**：`~/Downloads/FitLog-iOS`（本目录），已用 git 管理并推到私有仓库。

---

## 仓库

- 仓库：`https://github.com/<你的账号>/FitLog`（公开，分支 `main`）
- 本地目录就是这个仓库，`git push` 已验证可用（凭据在 macOS Keychain，由 UGit 的 GitHub 登录提供）
- 提交习惯：一个功能一个 commit；改完代码 + 推包后记得同步推送

## 一句话现状

用户要一个记录**日常健身 + 饮食**的 iOS App。原生 SwiftUI 版已经完成、编译通过、**装在他自己的 iPhone 上用着**（持续更新中）。
网页版 PWA 还在 `web-version/` 里，不再维护，只作为数据格式参考。

| 产物 | 位置 | 状态 |
| --- | --- | --- |
| 原生 App | `FitLog/` + `FitLog.xcodeproj` | ✅ 编译通过（0 error），模拟器界面全验过，真机已安装 |
| 网页版 PWA | `web-version/` | ✅ 早先完成（Windows 上 34 项 Playwright 测试通过），现在只是备查 |

**没有待修的已知 bug。** 用户在正常使用中，下一步基本取决于他上手后的反馈或新需求。

---

## 文件清单

```
~/Downloads/FitLog-iOS/            ← 唯一的项目目录（用户 Xcode 打开的就是它）
├── HANDOFF.md                     ← 本文件
├── CONVERSATION.md                ← 原 Windows 机器上的完整对话导出（8 轮）
├── README.md                      ← 给用户看的：怎么跑、怎么签名、常见问题
├── FitLog.xcodeproj/              ← 含共享 scheme，⌘R 可跑
├── FitLog/                        ← 原生源码（6 个 .swift + UI/11 + Assets + Info.plist）
├── screenshots/ios/               ← 11 张模拟器实拍
├── tools/ios-verify/              ← 编译 / 截图 / OCR 验证工具（见下）
├── tools/sync-to-active.sh        ← 【已删除】单副本后不需要了
└── web-version/                   ← 网页版 PWA（原 fitlog/，见下方大小写说明）
```

### ⚠️ 大小写陷阱（踩过，务必记住）

macOS 默认 APFS **大小写不敏感**：`fitlog` 和 `FitLog` 是**同一个目录**。

- 2026-12-07 收工时曾把工作区里的 `fitlog/`（网页版）搬进本目录，与 `FitLog/`（源码）同名冲突，
  一条 `rm -rf fitlog` 直接把源码目录删了（已从备份完整恢复并验证，无数据损失）。
- 所以网页版现在叫 **`web-version/`**。**永远不要**在本项目根目录下创建仅大小写不同的目录名。
- 同理：`~/Downloads/FitLog-iOS-x` 这类名字没问题，但别在项目里放 `fitlog`。

---

## 已验证 / 未验证

**已验证**

- 编译：Xcode 27.2 + iOS 27.2 SDK → `BUILD SUCCEEDED`，0 error、0 代码 warning
- 真机：用 `devicectl` 直接推包，装到用户 iPhone 上验证过（bundle/team 属个人配置，不入库）
- 模拟器：5 个 Tab、训练进行中页面、深色模式、近 7/30/90 天统计，逐页 OCR 核对过文字与数值
- 数据兼容：手写 AppData 结构 JSON（缺 `foods`/`templates`）能正常导入并回落到 SeedData 默认值

**未验证**

- 交互路径没有自动化测试（点「记饮食」→ 选食物 → 改份量 → 保存；组间休息倒计时走完；导出/导入面板）
- 网页版在本机没复跑 Playwright（缺依赖）
- Xcode 15/16 的向下兼容（只验证过 Xcode 27.2；代码用的是 iOS 17 API，理论兼容）

---

## 关键环境坑（下一个人必看）

**1. DSH 沙箱里跑 xcodebuild 会假报错**

满屏 `error: external macro implementation type 'SwiftUIMacros.StateMacro' could not be found;
swift-plugin-server produced malformed response`，看着像代码错，其实是插件服务器起不来
（根因 `sandbox-exec: sandbox_apply: Operation not permitted`，沙箱里不能再套沙箱）。

```bash
export CLANG_MODULE_CACHE_PATH=/tmp/fitlog-mc SWIFT_MODULE_CACHE_PATH=/tmp/fitlog-mc
xcodebuild -scheme FitLog -destination 'platform=iOS Simulator,name=iPhone Air' \
  -derivedDataPath /tmp/fitlog-final \
  OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox' build
```

**2. 直接推包到真机（不用让用户按 ⌘R）**

```bash
cd ~/Downloads/FitLog-iOS
xcodebuild -scheme FitLog -destination 'id=<设备UDID>' \
  -derivedDataPath /tmp/fitlog-dev -allowProvisioningUpdates \
  OTHER_SWIFT_FLAGS='$(inherited) -disable-sandbox' build
xcrun devicectl device install app --device <设备UDID> \
  /tmp/fitlog-dev/Build/Products/Debug-iphoneos/FitLog.app
```

免费账号签名 **7 天过期**，过期重推一次即可（数据不丢）。

**3. `simctl` 不能直接往 `~/Downloads` 写截图**

会被 macOS 目录保护拒绝（`You don't have permission to save the file`）。先截到 `/tmp` 再 `cp`。
`tools/ios-verify/shoot.sh` 已经这么处理了。

**4. 没有视觉模型时怎么验收 UI**

用 `tools/ios-verify/ocr.swift`（macOS Vision）把截图变成「文字 + 坐标」再核对：

```bash
swift tools/ios-verify/ocr.swift screenshots/ios/04-body.png
```

`tools/ios-verify/` 里还有：`shoot.sh`（一键重出全部截图）、`demo-data.py`（30 天演示数据）、
`make-session.py`（进行中的训练）；`mock-openai.py` / `probe-ai.md` 是早期接 AI 接口时留下的本地假服务，功能已删，仅作参考。

---

## 历史修复记录（都已验证）

| 日期 | 问题 | 处理 |
| --- | --- | --- |
| 2026-11 | 网页版 file:// 打开白屏 | 加单文件预览版 + 启动检测兜底页 |
| 2026-11 | 用户要原生 App | SwiftUI 重写，零依赖 |
| 2026-12-07 | 图表 X 轴标签重叠（30 天 30 个日期糊成一行） | Swift Charts 的 String 是**分类轴**，不认 desiredCount；体重/体脂/统计柱状图全改 `Date` 轴（顺带修了体脂不等距采样被排成等距的失真） |
| 2026-12-07 | 饮水均值算错（「平均每天 250 ml」） | `waterAvg` 原来按全部 7 天平均，没记水的日子被当成 0；改成只按有记录的天，新增 `waterLogDays` |
| 2026-12-07 | 体重 7 天没变却说「方向正确」 | 变化 < 0.2kg 时改说「体重基本没变，先把记录补全」，tone 从 good 改 info |
| 2026-12-10 | 饮水刻度太粗 / 记录饮食必须先建食物 / 自定义食物删不掉 | 饮水 ±250 → **±100**（今日快捷按钮同步，卡片加了步长说明）；新增 **QuickMealSheet**「只填营养数据（不保存食物）」，`MealItem.grams = 0`，DietView 有克数才显示 "60g·"，编辑时回退成 100g 份量；新增 `AppStore.removeFood(id:)`，食物行长按可删自定义食物（同时清掉收藏/最近） |
| 2026-12-08 | 用户要求把 A/B 两批建议功能全做 | 已实现 7 项（A1 动作历史+渐进超负荷、A2 营养成分表拍照识别、A3 本地提醒、A4 删除撤销、B5 常用组合、B6 周报、B7 训练热力图）。**B8 主屏小组件做不了**：需要 App Group 共享容器，免费签名不支持该 capability。全部在模拟器截图 + OCR 逐项验证 |
| 2026-12-08 | 每日目标是否考虑训练量 | 原来是固定值，训练消耗不参与。改为**训练消耗回填额度**：`settings.workoutCredit`（0 / 0.5 默认 / 1.0），`AppStore.kcalBudget(key:)` = 目标 + 训练消耗×比例，只统计 `energyKcal != nil` 的训练。今日圆环、饮食页、`Coach.todayFocus` 都改用额度；**周统计仍用固定目标**（避免训练日忽高忽低）。三种比例已在模拟器用 287kcal 训练验证：2,344 / 2,487 / 2,200 |
| 2026-12-08 | **点删除直接崩溃**（build 12） | 根因：历史列表用 `ForEach(recentHistory.indices, id: \.self)`，**用数组下标当身份**；删除后下标整体前移，SwiftUI 更新时越界，进程被杀。改为 `HistoryEntry`（`id = workout.id`）+ `ForEach(recentHistory)`。复现方式：启动 3 秒后自动调 `removeWorkout` → 修复前进程消失，修复后连删 3 条存活 |
| 2026-12-08 | 训练记录无法删除 | 新增 `AppStore.removeWorkout(id:key:)`；训练历史**长按**出「删除这条记录」，详情页底部也有红色「删除这条训练记录」，两处都带二次确认。用真实 `AppStore` 逻辑测试过：删对目标、删空后 `hasContent` 归零、删不存在的 id 不崩 |
| 2026-12-08 | 训练想直接读 iPhone 健身数据 / 不行就截图识别 | HealthKit 因**免费签名不支持 capability** 没做（付费账号可补）。改为**截图导入**：训练页右上角入口 → PhotosPicker → 本机 Vision OCR（zh-Hans）→ `WorkoutScan.parse` 抽名称/时长/消耗/日期 → 可编辑确认。`Workout` 新增 `energyKcal` / `source` 字段（旧数据兼容）。已用真实 Vision 输出端到端验证 |
| 2026-12-08 | **用户决定：AI 联网功能跑不通就删掉** | 已彻底移除：`Coach.askAI` / `AIError` / `AISettings` / `GatewayCookieJar` / 网关登录页（WKWebView）/ 设置里的 AI 配置 / AI 弹层里的「生成 AI 分析」卡片。`Info.plist` 里的 ATS 例外保留（无害，将来接接口还用得上）。**教练分析（本地规则引擎）保留**，弹层改名「教练分析」 |
| 2026-12-08 | 饮食要支持自定义重量，不强制按 100g 填营养值 | `Food.base` 从摆设变成真正生效的基准重量：`nutrition(grams:)` 改为 `grams / base`；自定义食物新增「这组营养值对应 N g」输入（默认 100）；食物列表显示 `每 30g` 这类动态标签；新建自定义食物后默认份量=它的 base。已用编译单元测试验证 30g/120kcal 的食物按 45g 记录 → 180kcal、蛋白 7.5g |
| 2026-12-07 | 手机侧请求返回 HTML 而非 JSON（提示「服务器返回的是网页」） | 网络层问题：请求被公司网络/代理/认证门户接管。新增 HTML 检测 + 页面标题提取，错误里直接给出标题和内容开头，便于判断是登录页还是拦截页 |

## 技术决策（别推翻）

- 最低 **iOS 17.0**（`@Observable` + Swift Charts），不能降到 16
- **零第三方依赖**，不用 SPM/CocoaPods
- 数据模型两版共用一套字段（`days/meals/workouts/goals/profile`），网页版导出的 JSON 能直接导入
- 存储：`Application Support/FitLog/data.json`（Codable + 文件，不用 SwiftData/CoreData）
- 教练分析：**纯本地规则引擎**，不联网、不需要 Key。不要把核心分析改成必须联网
- 图表日期轴一律用 `Date`，不要退回 `String`（丢抽稀 + 不等距采样失真）

---

## 下一步

- [ ] 等用户上手反馈（他习惯提具体 UI 修改，改完直接 `devicectl install` 推包，不用他按 ⌘R）
- [ ] 可选：**HealthKit 直连 / 主屏小组件** —— 两者都需要付费开发者账号（capability 限制），免费签名加了会装不上
- [ ] 可选：每周自动导出 JSON 备份到「文件」App
- [ ] 可选：训练模板分享/导入、体脂-体重双轴图
- [ ] 网页版（`web-version/`）若还要用：`sw.js` 的 `VERSION` 每次改前端都要 +1

## 沟通风格（沿用）

用户中文沟通，偏好**直接给结论 + 可执行步骤**，不喜欢含糊。涉及限制如实说明，不过度承诺。
UI 细节会提具体修改，照做并给预览图。
**教训**：报错还是英文/旧行为时，先怀疑「跑的是不是新包」，别急着改代码。
