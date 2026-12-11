# FitLog · 健身与饮食记录

一个为 iPhone 设计的「记录日常健身 + 饮食」App，纯网页实现，可安装到主屏幕全屏运行、离线可用。
数据全部保存在你自己的手机里，不经过任何服务器。

| 今日 | 饮食 | 训练中 |
| --- | --- | --- |
| ![今日](docs/screens/today.jpg) | ![饮食](docs/screens/diet.jpg) | ![训练](docs/screens/session.jpg) |

| 训练与模板 | AI 教练 | 深色模式 |
| --- | --- | --- |
| ![训练](docs/screens/train.jpg) | ![AI](docs/screens/ai.jpg) | ![深色](docs/screens/dark.jpg) |

## 功能

**饮食**
- 早餐 / 午餐 / 晚餐 / 加餐分开记录，按份量（g）自动换算热量与蛋白质、碳水、脂肪
- 内置 50+ 常见食物库，支持搜索、收藏常用、最近使用
- 自定义食物（按每 100g 填一次，永久留在食物库）
- 热量进度环 + 三大营养素进度条，超量标红
- 可以补记昨天及更早的饮食；一键复制前一天的记录

**训练**
- 自带「推 / 拉 / 腿 / 有氧」四个模板，可新建、编辑、删除模板
- 训练中逐组记录重量 × 次数，自动计时、总容量实时统计
- 完成一组自动开始组间休息倒计时（可 +15s / 跳过），可在设置里改成 60/90/120 秒
- 「自由训练」：不套模板，边练边加动作
- 训练历史按日期归档，点开看每个动作的组数与容量

**身体与统计**
- 体重、体脂记录 + 30 天趋势曲线、目标线、BMI、距目标差值
- 饮水打卡（8 个水杯或 ±250ml），按体重自动算目标
- 近 7 / 30 / 90 天：热量柱状图、宏量结构、训练次数与总容量、达标天数、连续记录
- 深色 / 浅色 / 跟随系统

**AI 教练**
- 内置离线分析引擎（不联网也能用）：热量偏离、蛋白质缺口、训练频率、体重方向、饮水、连续记录，给出状态分与建议
- 可选接入任意兼容 OpenAI 的大模型接口（DeepSeek、OpenAI、通义、本地 Ollama…），生成一份带数字的详细点评

**数据**
- 全部记录存在浏览器 localStorage（约等于本机数据库）
- 一键导出 / 导入 JSON 备份（导出文件不含 API Key）

## 在 iPhone 上使用

PWA 需要 HTTPS 才能安装和离线缓存。三种方式，推荐第一种：

### 方式一：部署到免费静态托管（最快，2 分钟）

1. 打开 [Netlify Drop](https://app.netlify.com/drop)
2. 把整个 `fitlog` 文件夹（或 `FitLog.zip`）拖进去
3. 拿到形如 `https://xxx.netlify.app` 的网址
4. iPhone 用 **Safari** 打开该网址 → 点底部「分享」→「添加到主屏幕」
5. 以后从主屏幕图标打开，就是全屏 App，断网也能用

Vercel / Cloudflare Pages / GitHub Pages 同理，把静态文件放上去即可（无需构建步骤）。

### 方式二：电脑本地预览（开发调试）

双击 `启动预览.bat`（自动找 Node.js 或 Python），然后浏览器打开 <http://localhost:4173>。

### 方式三：同一 Wi-Fi 下用手机访问

1. 双击 `启动预览.bat`，或用 `node tools/serve.mjs`
2. 终端会打印形如 `http://192.168.1.8:4173` 的地址，在 iPhone Safari 打开
3. 注意：局域网 HTTP 不是安全上下文，**可以正常使用和记录，但无法离线缓存**，重新打开需要电脑开着

## 打开是空白页？

**原因：直接双击 `index.html` 用 file:// 打开。** 浏览器出于安全策略会拦截 ES Module 模块脚本
（`Access to script … has been blocked by CORS policy`），页面就什么都不显示 —— 不是 App 坏了。

正确的打开方式，任选一种：

| 场景 | 做法 |
| --- | --- |
| 只想在电脑上看一眼 | 双击同目录下的 **`单文件预览.html`**（脚本已内联，file:// 也能跑） |
| 想在电脑上正常使用 / 调试 | 双击 **`启动预览.bat`**，打开 http://localhost:4173 |
| 想装到 iPhone | 把文件夹或 `FitLog.zip` 拖到 [Netlify Drop](https://app.netlify.com/drop)，用 `https://` 网址访问 |

如果按上面方式打开仍然空白，页面现在会显示一个提示页并列出失败原因（不会再是一整片白），
把提示内容发我即可定位。

> `单文件预览.html` 仅用于本机预览：不能安装成 PWA，也没有离线缓存和自动更新。正式使用请走 HTTPS 部署。

## 接入 AI 大模型（可选）

App 内的「设置 → AI 教练」填三项即可：

| 服务 | 接口地址 | 模型名称 |
| --- | --- | --- |
| DeepSeek | `https://api.deepseek.com/v1` | `deepseek-chat` |
| OpenAI | `https://api.openai.com/v1` | `gpt-4o-mini` |
| 本地 Ollama | `http://localhost:11434/v1` | `qwen2.5` |

- Key 只保存在本机浏览器，导出备份时会自动剔除
- 请求由浏览器直接发往该地址，需要接口允许跨域（CORS）
- 不填 Key 也能用，此时只显示本地规则引擎的分析

## 数据与隐私

- 不注册、不登录、不上传，无任何埋点
- 换手机或清理浏览器数据前，请到「设置 → 导出备份」保存 JSON
- iOS 对长期不使用的网页有存储清理策略，建议每月导出一次备份
- 备份文件里的 `data.days` 是全部记录，可直接用编辑器查看

## 项目结构

```
fitlog/
├── index.html              入口
├── 单文件预览.html          单文件版（脚本样式已内联，双击即可看界面）
├── manifest.webmanifest    PWA 配置
├── sw.js                   Service Worker（离线缓存）
├── styles/app.css           全部样式（含深色模式、安全区适配）
├── src/
│   ├── app.js               路由、外壳、启动
│   ├── store.js             数据模型与本地持久化
│   ├── data.js              食物库 / 训练模板 / 默认目标
│   ├── coach.js             本地分析引擎 + 大模型调用
│   ├── charts.js            SVG 折线图 / 柱状图
│   ├── ui.js                图标、弹层、Toast、进度环
│   ├── util.js              日期与数字工具
│   └── views/               今日 / 训练 / 饮食 / 身体 / 统计 / 训练中 / 设置
├── assets/                  图标（PWA / iOS touch icon）
├── tools/serve.mjs          零依赖本地静态服务器
└── docs/screens/            README 截图
```

## 想改点什么

- **每日热量 / 蛋白目标**：设置页手改，或点「按身体数据自动计算」（Mifflin-St Jeor + 活动系数，减脂 -15%）
- **食物库**：`src/data.js` 的 `SEED_FOODS`，格式为「每 100g：热量、蛋白、碳水、脂肪」
- **训练模板**：`src/data.js` 的 `SEED_TEMPLATES`，或直接在 App 里新建
- **主题色**：`styles/app.css` 顶部的 `--accent` / `--accent2`
- **组间休息默认值**：设置页 60 / 90 / 120 秒

## 已知限制

- 纯前端，无多设备云同步（可手动导出 / 导入）
- 不读取 Apple 健康 / 体能训练数据，需要手动记录（也是它的定位：轻、快、离线）
- AI 深度分析依赖你自备的接口与 Key

---

如果之后想要原生版本（SwiftUI / React Native）或加上云同步，这套数据模型和界面可以直接复用。
