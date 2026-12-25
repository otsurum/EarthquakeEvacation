import SwiftUI

/// 今どの段にいて、あと何秒か。今いる場所で出来ること。
///
/// 色だけで段や状態を表さない。言葉と形を必ず添える。
///
/// 残り秒を読むのはこの画面だけにしてある。毎フレーム変わる値なので、
/// 上の階層で読むと 3D の画面まで巻き込んで作り直しになる。
struct HUDView: View {
    let session: GameSession

    var body: some View {
        VStack {
            // 上の帯には押せるものが無い。素通しにしないと、部屋へのタップを飲む。
            status
                .allowsHitTesting(false)

            Spacer()

            palette
        }
    }

    // MARK: - 上の帯

    @ViewBuilder private var status: some View {
        VStack(spacing: 8) {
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
                if session.health < RoomState.fullHealth {
                    Divider().frame(height: 18)
                    health
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: .capsule)

            if session.room.gasLeaking {
                warning("You can smell gas", symbol: "aqi.medium")
            }
            if session.room.stoveOn, session.phase == .aftermath {
                warning("The stove is still burning", symbol: "flame")
            }
        }
        .padding(.top, 16)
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
            ProgressView(value: Double(session.health) / Double(RoomState.fullHealth))
                .frame(width: 56)
        }
        .foregroundStyle(.red)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Hurt, \(session.health) percent of your strength left"))
    }

    /// 気づいてほしいこと。印と言葉の両方を出す。
    private func warning(_ text: LocalizedStringKey, symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.subheadline.bold())
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: .capsule)
    }

    // MARK: - 行動パレット

    /// 今いる場所で出来ることと、身を守る姿勢。
    ///
    /// 姿勢は押し続けではなく入り切りにしてある。押さえたままでは部屋を見回せない。
    @ViewBuilder private var palette: some View {
        VStack(spacing: 12) {
            let actions = session.availableActions
            if !actions.isEmpty {
                HStack(spacing: 12) {
                    ForEach(actions, id: \.self) { action in
                        Button(Self.title(for: action)) {
                            session.perform(action)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }

            if session.phase == .shaking {
                posture
            }
        }
        .padding(.bottom, 28)
    }

    @ViewBuilder private var posture: some View {
        let holding = session.holdingPosture
        Button {
            session.setHoldingPosture(!holding)
        } label: {
            // 作品名と同じ言い回しは使えない（文言のシンボルがぶつかる）。
            // 2 つの状態で標語の前半と後半を分けて見せる。
            Label(
                holding ? "Holding on" : "Drop and cover",
                systemImage: holding ? "checkmark.shield.fill" : "shield")
                .font(.title3.bold())
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
        }
        .buttonStyle(.borderedProminent)
        .tint(holding ? .green : .accentColor)
    }

    // MARK: - 文言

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

    private static func title(for action: PlayerAction) -> LocalizedStringKey {
        switch action {
        case .turnOffStove: "Turn off the stove"
        case .closeGasValve: "Close the gas valve"
        case .turnOffBreaker: "Turn off the breaker"
        case .openFrontDoor: "Open the front door"
        case .putOnShoes: "Put on shoes"
        case .leave: "Go outside"
        }
    }
}

#Preview {
    HUDView(session: GameSession())
        .background(.black)
}
