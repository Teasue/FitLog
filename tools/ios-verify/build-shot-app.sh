set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"   # 项目根（含 FitLog.xcodeproj）
SRC="$ROOT"
DST=/tmp/FitLog-shot
rm -rf "$DST" && cp -R "$SRC" "$DST"
python3 - <<'PY'
p = '/tmp/FitLog-shot/FitLog/FitLogApp.swift'
s = open(p).read()
old_start = s.index('@MainActor\nstruct RootView: View {')
new_root = '''@MainActor
struct RootView: View {
    @Environment(AppStore.self) private var store
    @State private var selection: Int = RootView.initialTab

    static var initialTab: Int {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-fitlog-tab"), i + 1 < args.count, let v = Int(args[i + 1]) {
            return v
        }
        #endif
        return 0
    }

    var body: some View {
        @Bindable var store = store
        TabView(selection: $selection) {
            TodayView()
                .tabItem { Label("今日", systemImage: "house.fill") }
                .tag(0)
            TrainView()
                .tabItem { Label("训练", systemImage: "dumbbell.fill") }
                .tag(1)
            DietView()
                .tabItem { Label("饮食", systemImage: "fork.knife") }
                .tag(2)
            BodyView()
                .tabItem { Label("身体", systemImage: "figure.stand") }
                .tag(3)
            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.fill") }
                .tag(4)
        }
        .tint(Palette.accent)
        .overlay(alignment: .bottom) { ToastOverlay() }
        .fullScreenCover(isPresented: $store.presentSession) {
            SessionView()
        }
        .onAppear {
            if store.data.session != nil { store.presentSession = true }
        }
    }
}
'''
open(p,'w').write(s[:old_start] + new_root)

q = '/tmp/FitLog-shot/FitLog/UI/StatsView.swift'
t = open(q).read()
t = t.replace('    @State private var span = 7',
'''    @State private var span: Int = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-fitlog-span"), i + 1 < args.count, let v = Int(args[i + 1]) { return v }
        #endif
        return 7
    }()''')
open(q,'w').write(t)
print("patched shot copy")
PY
