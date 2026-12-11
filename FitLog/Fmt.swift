import Foundation
import SwiftUI
import UIKit

// MARK: - 日期与数字

enum Fmt {
    static let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Locale(identifier: "zh_CN")
        cal.timeZone = .current
        return cal
    }()

    static let keyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let weekdayNames = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]

    static func key(_ date: Date = Date()) -> String {
        keyFormatter.string(from: date)
    }

    static func date(_ key: String) -> Date {
        keyFormatter.date(from: key) ?? Date()
    }

    static func addDays(_ key: String, _ offset: Int) -> String {
        let d = date(key)
        let next = calendar.date(byAdding: .day, value: offset, to: d) ?? d
        return self.key(next)
    }

    static func daysBetween(_ from: String, _ to: String) -> Int {
        let a = date(from)
        let b = date(to)
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }

    static func weekday(_ key: String) -> String {
        let idx = calendar.component(.weekday, from: date(key)) - 1
        return weekdayNames[max(0, min(6, idx))]
    }

    static func relDay(_ key: String) -> String {
        let diff = daysBetween(key, Fmt.key())
        if diff == 0 { return "今天" }
        if diff == 1 { return "昨天" }
        if diff == 2 { return "前天" }
        let d = date(key)
        return "\(calendar.component(.month, from: d))月\(calendar.component(.day, from: d))日 \(weekday(key))"
    }

    static func shortDate(_ key: String) -> String {
        shortDate(date(key))
    }

    static func shortDate(_ date: Date) -> String {
        "\(calendar.component(.month, from: date))/\(calendar.component(.day, from: date))"
    }

    static func monthDay(_ key: String) -> String {
        let d = date(key)
        return "\(calendar.component(.month, from: d))月\(calendar.component(.day, from: d))日"
    }

    static let decimal: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "zh_CN")
        f.maximumFractionDigits = 0
        return f
    }()

    static func int(_ value: Double) -> String {
        decimal.string(from: NSNumber(value: value.rounded())) ?? String(Int(value.rounded()))
    }

    static func num(_ value: Double, _ digits: Int = 0) -> String {
        String(format: "%.\(digits)f", value)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        if seconds < 60 { return "不到 1 分钟" }
        let minutes = Int((seconds / 60).rounded())
        if minutes < 60 { return "\(minutes) 分钟" }
        let h = minutes / 60
        let m = minutes % 60
        return m == 0 ? "\(h) 小时" : "\(h) 小时 \(m) 分"
    }

    static func timeHM(_ millis: Double) -> String {
        let date = Date(timeIntervalSince1970: millis / 1000)
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", comps.hour ?? 0, comps.minute ?? 0)
    }

    static func mmss(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    static func clamp(_ value: Double, _ lower: Double, _ upper: Double) -> Double {
        min(max(value, lower), upper)
    }

    static func percent(_ part: Double, _ whole: Double) -> Double {
        guard whole > 0 else { return 0 }
        return clamp(part / whole * 100, 0, 100)
    }
}

// MARK: - 颜色

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        let r, g, b, a: Double
        if s.count == 8 {
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        } else {
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// 浅色 / 深色两套色值，自动跟随系统
    static func dynamic(light: String, dark: String) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        if s.count == 8 {
            let r = CGFloat((value >> 24) & 0xFF) / 255
            let g = CGFloat((value >> 16) & 0xFF) / 255
            let b = CGFloat((value >> 8) & 0xFF) / 255
            let a = CGFloat(value & 0xFF) / 255
            self.init(red: r, green: g, blue: b, alpha: a)
        } else {
            let r = CGFloat((value >> 16) & 0xFF) / 255
            let g = CGFloat((value >> 8) & 0xFF) / 255
            let b = CGFloat(value & 0xFF) / 255
            self.init(red: r, green: g, blue: b, alpha: 1)
        }
    }
}

enum Palette {
    static let bg = Color.dynamic(light: "#F2F3F7", dark: "#0A0B0F")
    static let card = Color.dynamic(light: "#FFFFFF", dark: "#14161C")
    static let text = Color.dynamic(light: "#0E1015", dark: "#F4F5F7")
    static let text2 = Color.dynamic(light: "#6B6F7A", dark: "#9AA0AB")
    static let text3 = Color.dynamic(light: "#8B909A", dark: "#8A909C")
    static let sep = Color.dynamic(light: "#0E10150F", dark: "#FFFFFF17")
    static let sepStrong = Color.dynamic(light: "#0E101523", dark: "#FFFFFF28")
    static let accent = Color(hex: "#FF6B2C")
    static let accent2 = Color(hex: "#FF9A3C")
    static let accentSoft = Color(hex: "#FF6B2C").opacity(0.14)
    static let protein = Color(hex: "#FF7A59")
    static let carb = Color(hex: "#F0AB2E")
    static let fat = Color(hex: "#8B7CF6")
    static let good = Color(hex: "#21B573")
    static let warn = Color(hex: "#F59E0B")
    static let danger = Color(hex: "#FF453A")
    static let info = Color(hex: "#3B82F6")
    static let water = Color(hex: "#38BDF8")
    static let ringTrack = Color.dynamic(light: "#0E101514", dark: "#FFFFFF1F")
    static let heroTop = Color(hex: "#23262F")
    static let heroBottom = Color(hex: "#121318")
}

// MARK: - 触感

@MainActor
enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warn() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func rigid() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }
}

// MARK: - 简易 Toast 状态

struct ToastMessage: Identifiable, Equatable {
    enum Kind { case normal, success, warn, danger }
    let id = UUID()
    var text: String
    var kind: Kind = .normal
}
