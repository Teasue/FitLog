import SwiftUI

@MainActor
struct CoachSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private var analysis: Analysis { Coach.analyze(store) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    scoreCard
                    if !analysis.insights.isEmpty {
                        insightsCard
                    }
                    if !analysis.tips.isEmpty {
                        tipsCard
                    }
                    Text("分析由 App 内置规则引擎在你手机上本地计算，不会上传任何数据，仅供参考、不构成医疗建议。")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.text3)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
                .padding(16)
            }
            .background(Palette.bg)
            .navigationTitle("教练分析")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private var scoreCard: some View {
        let a = analysis
        let tone: Color = a.score >= 80 ? Palette.good : (a.score >= 60 ? Palette.accent : Palette.warn)
        return CardBox {
            HStack(spacing: 16) {
                RingView(
                    progress: Double(a.score) / 100,
                    size: 92,
                    lineWidth: 9,
                    color: tone,
                    track: Palette.ringTrack
                ) {
                    VStack(spacing: 0) {
                        Text("\(a.score)").font(.system(size: 26, weight: .heavy)).foregroundStyle(Palette.text)
                        Text("状态分").font(.system(size: 10)).foregroundStyle(Palette.text3)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(a.headline)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Palette.text)
                    Text(a.summary.loggedDays > 0
                         ? "近 7 天记录了 \(a.summary.loggedDays) 天饮食、\(a.summary.trainingDays) 次训练，连续记录 \(a.summary.streak) 天。"
                         : "记录越多，分析越准确。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Palette.text3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var insightsCard: some View {
        VStack(spacing: 9) {
            ForEach(analysis.insights) { insight in
                let tone = color(for: insight.tone)
                HStack(alignment: .top, spacing: 11) {
                    Image(systemName: insight.symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(tone)
                        .frame(width: 30, height: 30)
                        .background(tone.opacity(0.16), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(insight.title)
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundStyle(tone)
                        Text(insight.text)
                            .font(.system(size: 12.5))
                            .foregroundStyle(Palette.text2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(tone.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("下一步")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Palette.text3)
                .padding(.horizontal, 4)
            ForEach(analysis.tips.indices, id: \.self) { index in
                let tip = analysis.tips[index]
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.accent)
                        .frame(width: 20, height: 20)
                        .background(Palette.accentSoft, in: Circle())
                    Text(tip)
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }

    private func color(for tone: Insight.Tone) -> Color {
        switch tone {
        case .good: return Palette.good
        case .warn: return Palette.warn
        case .info: return Palette.info
        }
    }
}
