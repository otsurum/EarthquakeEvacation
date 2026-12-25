import SwiftUI

/// 今どの段にいて、あと何秒かを出す。
///
/// 色だけで段を表さない。言葉と秒数の両方を必ず添える。
///
/// 残り秒を読むのはこの画面だけにしてある。毎フレーム変わる値なので、
/// 上の階層で読むと 3D の画面まで巻き込んで作り直しになる。
///
/// 触れるものは何も無い。`allowsHitTesting(false)` を付けていないと、
/// 上端に敷いた帯が部屋へのタップを飲んでしまう。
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
                if session.health < GameSession.fullHealth {
                    Divider().frame(height: 18)
                    health
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: .capsule)
            .padding(.top, 16)

            Spacer()
        }
        .allowsHitTesting(false)
    }

    /// 怪我の具合。満タンのあいだは出さない。
    ///
    /// 色だけで表さない。言葉と、残りの割合を形でも添える。
    ///
    /// 体力が尽きた場合はここに出ない。0 になった時点で結果へ移るので、この画面は消えている。
    /// 動けなくなったことは `ResultView` が伝える。
    @ViewBuilder private var health: some View {
        HStack(spacing: 8) {
            Image(systemName: "cross.case")
            Text("Hurt")
                .font(.headline)
            ProgressView(value: Double(session.health) / Double(GameSession.fullHealth))
                .frame(width: 56)
        }
        .foregroundStyle(.red)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Hurt, \(session.health) percent of your strength left"))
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
