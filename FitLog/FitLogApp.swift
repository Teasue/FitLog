import SwiftUI

@main
@MainActor
struct FitLogApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(Palette.accent)
                .preferredColorScheme(preferredScheme)
        }
    }

    private var preferredScheme: ColorScheme? {
        switch store.data.settings.theme {
        case .auto: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
struct RootView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        TabView {
            TodayView()
                .tabItem { Label("今日", systemImage: "house.fill") }
            TrainView()
                .tabItem { Label("训练", systemImage: "dumbbell.fill") }
            DietView()
                .tabItem { Label("饮食", systemImage: "fork.knife") }
            BodyView()
                .tabItem { Label("身体", systemImage: "figure.stand") }
            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.fill") }
        }
        .tint(Palette.accent)
        .overlay(alignment: .bottom) { ToastOverlay() }
        .fullScreenCover(isPresented: $store.presentSession) {
            SessionView()
        }
        .onAppear {
            if store.data.session != nil { store.presentSession = true }
            let settings = store.data.settings
            Reminders.sync(
                meals: settings.remindMeals,
                mealMinutes: settings.mealReminderMinutes,
                weight: settings.remindWeight,
                weightMinutes: settings.weightReminderMinutes
            )
        }
    }
}
