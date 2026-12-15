import SwiftUI
import UIKit

// MARK: - 环形进度

@MainActor
struct RingView<Content: View>: View {
    var progress: Double
    var size: CGFloat
    var lineWidth: CGFloat
    var color: Color
    var track: Color
    var content: () -> Content

    init(
        progress: Double,
        size: CGFloat = 120,
        lineWidth: CGFloat = 10,
        color: Color,
        track: Color,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.progress = progress
        self.size = size
        self.lineWidth = lineWidth
        self.color = color
        self.track = track
        self.content = content
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.0001, min(progress, 1)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: progress)
            content()
        }
        .frame(width: size, height: size)
    }
}

// MARK: - 卡片

@MainActor
struct CardBox<Content: View>: View {
    var padding: CGFloat
    var fill: Color
    var content: () -> Content

    init(padding: CGFloat = 16, fill: Color = Palette.card, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.fill = fill
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Palette.sep, lineWidth: 1)
            )
    }
}

// MARK: - 宏量进度条

@MainActor
struct MacroBar: View {
    var label: String
    var value: Double
    var goal: Double
    var color: Color
    var onDark: Bool = false

    private var ratio: Double {
        guard goal > 0 else { return 0 }
        return min(max(value / goal, 0), 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(label)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(onDark ? Color.white.opacity(0.62) : Palette.text2)
                Spacer(minLength: 4)
                HStack(spacing: 0) {
                    Text(Fmt.int(value))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(onDark ? Color.white : Palette.text)
                    Text("/\(Fmt.int(goal))g")
                        .font(.system(size: 10.5))
                        .foregroundStyle(onDark ? Color.white.opacity(0.45) : Palette.text3)
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(onDark ? Color.white.opacity(0.14) : Palette.ringTrack)
                    Capsule()
                        .fill(color)
                        .frame(width: max(0, geo.size.width * ratio))
                }
            }
            .frame(height: 5)
        }
    }
}

// MARK: - 小标题

@MainActor
struct SectionHeader: View {
    var title: String
    var trailing: String?
    var action: (() -> Void)?

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Palette.text)
            Spacer()
            if let trailing, let action {
                Button(action: action) {
                    HStack(spacing: 2) {
                        Text(trailing)
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.text3)
                }
            } else if let trailing {
                Text(trailing)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.text3)
            }
        }
    }
}

// MARK: - 按钮样式

struct AccentButtonStyle: ButtonStyle {
    var height: CGFloat = 48
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                LinearGradient(colors: [Palette.accent2, Palette.accent], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SoftButtonStyle: ButtonStyle {
    var height: CGFloat = 44
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Palette.accent)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(Palette.accentSoft)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct GhostButtonStyle: ButtonStyle {
    var height: CGFloat = 44
    var danger: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(danger ? Palette.danger : Palette.text2)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(Palette.sepStrong, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - 标签

@MainActor
struct TagPill: View {
    var text: String
    var color: Color = Palette.accent
    var background: Color = Palette.accentSoft

    var body: some View {
        Text(text)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(background)
            .clipShape(Capsule())
    }
}

// MARK: - 图标圆形按钮

@MainActor
struct IconCircleButton: View {
    var symbol: String
    var size: CGFloat = 38
    var iconSize: CGFloat = 17
    var color: Color = Palette.text2
    var background: Color = Palette.card
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: size, height: size)
                .background(background, in: Circle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 空状态

@MainActor
struct EmptyHint: View {
    var symbol: String
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(Palette.text3)
                .frame(width: 52, height: 52)
                .background(Palette.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)
            Text(message)
                .font(.system(size: 12.5))
                .foregroundStyle(Palette.text3)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
    }
}

// MARK: - Toast

@MainActor
struct ToastOverlay: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        VStack {
            Spacer()
            if let toast = store.toast {
                Text(toast.text)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(background(for: toast.kind), in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                    .padding(.bottom, 96)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: store.toast)
        .allowsHitTesting(false)
    }

    private func background(for kind: ToastMessage.Kind) -> Color {
        switch kind {
        case .normal: return Color(hex: "#16181E").opacity(0.95)
        case .success: return Color(hex: "#187A52")
        case .warn: return Color(hex: "#9E680C")
        case .danger: return Color(hex: "#B02C26")
        }
    }
}

// MARK: - 阴影

extension View {
    func cardShadow() -> some View {
        shadow(color: Color.black.opacity(0.05), radius: 14, x: 0, y: 8)
    }
}

// MARK: - 小数 / 整数输入框（用字符串持有编辑状态，避免「60.」被回写成「60」）

struct DecimalField: View {
    let placeholder: String
    @Binding var value: Double
    var fontSize: CGFloat = 16
    var alignment: TextAlignment = .center

    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .keyboardType(.decimalPad)
            .multilineTextAlignment(alignment)
            .font(.system(size: fontSize, weight: .semibold))
            .focused($focused)
            .onAppear { text = Self.format(value) }
            .onChange(of: text) { _, newValue in
                let cleaned = newValue.replacingOccurrences(of: ",", with: ".")
                if cleaned.isEmpty { value = 0; return }
                if let parsed = Double(cleaned) { value = parsed }
            }
            .onChange(of: value) { _, newValue in
                if !focused { text = Self.format(newValue) }
            }
    }

    /// 编辑时原样保留「60.」，失焦后才用这个格式化
    static func format(_ value: Double) -> String {
        guard value != 0 else { return "" }
        if value == value.rounded() { return String(Int(value)) }
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }
}

struct IntegerField: View {
    let placeholder: String
    @Binding var value: Int
    var fontSize: CGFloat = 16
    var alignment: TextAlignment = .center

    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .keyboardType(.numberPad)
            .multilineTextAlignment(alignment)
            .font(.system(size: fontSize, weight: .semibold))
            .focused($focused)
            .onAppear { text = value == 0 ? "" : String(value) }
            .onChange(of: text) { _, newValue in
                let digits = newValue.filter { $0.isNumber }
                if digits != newValue { text = digits }
                value = Int(digits) ?? 0
            }
            .onChange(of: value) { _, newValue in
                if !focused { text = newValue == 0 ? "" : String(newValue) }
            }
    }
}
