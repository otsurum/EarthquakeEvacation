import SwiftUI

/// 今どの段にいて、あと何秒かを出す。
///
/// 色だけで段を表さない。言葉と秒数の両方を必ず添える。
///
/// 残り秒を読むのはこの画面だけにしてある。毎フレーム変わる値なので、
/// 上の階層で読むと 3D の画面まで巻き込んで作り直しになる。
struct HUDView: View {
    let session: GameSession

    var body: some View {
        VStack {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(Self.title(for: session.phase))
                    .font(.headline)
                if let remaining = session.remainingInPhase {
                    let seconds = Int(remaining.rounded(.up))
                    // 数字そのものは訳す対象ではないので、文言のキーにしない。
                    // 読み上げには単位の付いた言い方を別に与える。
                    Text(verbatim: seconds.formatted())
                        .font(.headline.monospacedDigit())
                        .accessibilityLabel(Text("\(seconds) seconds left"))
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: .capsule)
            .padding(.top, 16)

            Spacer()
        }
    }

    /// 段ごとの見出し。プレイヤーに「今なにをする時間か」が伝わる言い方にする。
    private static func title(for phase: GamePhase) -> LocalizedStringKey {
        switch phase {
        case .notice: "Get ready"
        case .daily: "An ordinary afternoon"
        case .warning: "Earthquake warning"
        case .shaking: "Shaking"
        case .aftermath: "The shaking has stopped"
        case .result: "Done"
        }
    }
}

#Preview {
    HUDView(session: GameSession())
        .background(.black)
}
