# 验证 AI 接口 / 分析文案（不点界面也能测）

点不到「生成 AI 分析」按钮时，用启动参数让 App 自己跑一次，把结果写到沙盒 Documents 里。

1. 起一个假的 OpenAI 兼容接口（绑 0.0.0.0 才能用非回环地址测）：

   ```bash
   python3 tools/ios-verify/mock-openai.py      # 监听 0.0.0.0:8765，响应 /v1/chat/completions
   ```

2. 在临时工程里注入探针（**只改 /tmp 副本，不动源码**），编译安装：

   ```swift
   // RootView.onAppear 里，DEBUG 包裹
   if args.contains("-fitlog-ai-probe") {
       Task { @MainActor in
           var out: String
           do { out = "OK\n" + (try await Coach.askAI(store, analysis: Coach.analyze(store))) }
           catch { out = "ERR\n" + error.localizedDescription }
           let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
           try? out.write(to: dir.appendingPathComponent("probe.txt"), atomically: true, encoding: .utf8)
       }
   }
   ```

3. 把 `data.json` 里的 `settings.ai.baseUrl` 指到假接口，启动：

   ```bash
   xcrun simctl launch booted com.fitlog.app -fitlog-ai-probe
   C=$(xcrun simctl get_app_container booted com.fitlog.app data)
   cat "$C/Documents/probe.txt"
   ```

4. 同理可以用 `-fitlog-analysis-probe` 把 `Coach.analyze` 的洞察与 tips 全量 dump 出来，
   用来核对文案（就不用靠截图 OCR 了）。

## 网络层探针（响应是 HTML 时用）

手机上报「返回的是网页」时，需要知道请求到底被谁接了。用同一套 DEBUG 探针，直接抓状态码、响应头和页面标题：

```swift
// RootView.onAppear 里，DEBUG 包裹
if ProcessInfo.processInfo.arguments.contains("-fitlog-net-probe") {
    Task { @MainActor in
        let base = store.data.settings.ai.baseURL
        // 分别 GET {base}/models 和 POST {base}/chat/completions
        // 把 status / Content-Type / Server / Location / finalURL / body[:600] 写进 Documents/netprobe.txt
    }
}
```

```bash
D=<设备UDID>
xcrun devicectl device process launch --device $D <你的 Bundle ID> -- -fitlog-net-probe
#                                                          ↑ 启动参数前必须加 --，否则 devicectl 会当成自己的选项
xcrun devicectl device copy from --device $D --domain-type appDataContainer \
  --domain-identifier <bundleid> --source "Documents/netprobe.txt" --destination /tmp/netprobe.txt
```

**两个坑**

1. 启动参数以 `-` 开头时，必须用 `--` 和 bundle id 隔开，否则 devicectl 报 Usage。
2. **设备锁屏时无法启动 App**（`FBSOpenApplicationErrorDomain error 7 / Locked`），连接和安装不需要解锁，但 launch 需要。

## 读设备上的 App 配置 / 数据

```bash
xcrun devicectl device copy from --device $D --domain-type appDataContainer \
  --domain-identifier <你的 Bundle ID> \
  --source "Library/Application Support/FitLog/data.json" --destination /tmp/user-data.json
```

调试完记得把临时文件（含 API Key）从模拟器/临时目录清掉。
