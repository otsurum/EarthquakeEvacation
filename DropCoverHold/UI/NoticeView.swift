import SwiftUI

/// 始める前の告知。揺れと警報音が出ることを先に伝える。
///
/// 揺れの強さはここで選べる。0 にしても最後まで通る。
struct NoticeView: View {
    let session: GameSession

    /// 画面の動きを抑える設定。強さの初期値をこれで決める。
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 24) {
            Text("Drop, Cover, Hold On")
                .font(.largeTitle.bold())

            VStack(spacing: 12) {
                Text("You are at home when an earthquake warning sounds. What you do next is scored out of 100.")
                Text("This includes simulated shaking and a warning tone. The tone is made up for this app; it is not a real emergency alert.")
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: 520)

            intensityControl

            Button(action: session.start) {
                Text("Start")
                    .font(.title3.bold())
                    .padding(.horizontal, 40)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
        .onAppear {
            session.applyDefaultShakeStrength(reduceMotion: reduceMotion)
        }
    }

    /// 揺れの強さ。4 段から選ぶ。
    ///
    /// つまみの位置ではなく言葉で選ばせる。どれを選んでいるかが読み上げでも分かる。
    @ViewBuilder private var intensityControl: some View {
        VStack(spacing: 8) {
            Text("How strong should the shaking look?")
                .font(.subheadline)

            Picker("How strong should the shaking look?", selection: selection) {
                ForEach(ShakeStrength.allCases, id: \.self) { strength in
                    Text(Self.title(for: strength)).tag(strength)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 420)

            Text("The warning, the dust and the falling bookshelf happen at every setting. Only the camera movement changes.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
        }
    }

    private var selection: Binding<ShakeStrength> {
        Binding(
            get: { session.shakeStrength },
            set: { session.chooseShakeStrength($0) })
    }

    private static func title(for strength: ShakeStrength) -> LocalizedStringKey {
        switch strength {
        case .none: "None"
        case .gentle: "Gentle"
        case .moderate: "Moderate"
        case .full: "Full"
        }
    }
}

#Preview {
    NoticeView(session: GameSession())
}
