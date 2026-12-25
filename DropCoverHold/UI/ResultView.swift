import SwiftUI

/// 体験の終わり。点と内訳とランクと、取りこぼした行動の解説。
///
/// **解説がこの作品の本体。** 点数は読んでもらうための動機づけで、
/// 「なぜそうするのか」が 1〜2 文で残ることのほうが目的に適う。
///
/// 落とした項目の解説は黙っていても出る。取れた項目の解説も、押せば読める。
/// 満点だった人にも何をすべきだったかが残るようにするため。
///
/// 解説の文そのものは `ScoreAdvice` が持つ。成果物の本体なので、
/// 画面の中ではなくテストの届く場所に置いてある。
///
/// 行き止まりにしないよう、やり直す導線を必ず置く。
struct ResultView: View {
    let session: GameSession

    /// 取れた項目の解説も開くか。落とした項目の解説は、これに関わらず出る。
    @State private var showingEverything = false

    var body: some View {
        let score = session.score

        ScrollView {
            VStack(spacing: 24) {
                header(score)

                if session.health == 0 {
                    incapacitated
                }

                breakdown(score)

                if score.lines.contains(where: { $0.isFull }) {
                    Button {
                        showingEverything.toggle()
                    } label: {
                        Text(showingEverything
                            ? "Hide the steps you got right"
                            : "Show the steps you got right")
                    }
                    .buttonStyle(.bordered)
                }

                if !score.penalties.isEmpty {
                    penalties(score)
                }

                Button(action: session.restart) {
                    Text("Try again")
                        .font(.title3.bold())
                        .padding(.horizontal, 40)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(40)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
    }

    // MARK: - 点とランク

    @ViewBuilder private func header(_ score: ScoreBreakdown) -> some View {
        VStack(spacing: 8) {
            // ランクは文字で出す。記号や色だけにしない。
            Text(Self.title(for: score.rank))
                .font(.largeTitle.bold())
            Text("\(score.total) out of 100")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var incapacitated: some View {
        // 黙って終わると、何がいけなかったのか分からないまま終わる。
        //
        // 「壁を背にした家具は前方に倒れてきます」は
        // 消防庁 地震防災マニュアル（`QuakeHazard.fallDirection(of:)` に出典）。
        // 「揺れる前に」離れると書いているのは、揺れの最中に動くほうが危険だから。
        // USGS と ShakeOut は揺れている最中の移動を勧めていない（FEMA は数歩なら可)。
        // NOTES.md に出典。
        VStack(spacing: 8) {
            Label("Unable to move", systemImage: "figure.fall")
                .font(.title3.bold())
            Text("The bookshelf came down on you. Furniture with its back to a wall topples forwards into the room, so move away from it before the shaking starts.")
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - 内訳

    @ViewBuilder private func breakdown(_ score: ScoreBreakdown) -> some View {
        VStack(spacing: 0) {
            ForEach(score.lines, id: \.item) { line in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 12) {
                        // 満点かどうかを印でも示す。色だけに頼らない。
                        Image(systemName: line.isFull ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(line.isFull ? .green : .secondary)
                        Text(Self.title(for: line.item))
                        Spacer()
                        Text(verbatim: "\(line.earned) / \(line.possible)")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(line.isFull ? .primary : .secondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(Self.title(for: line.item)))
                    .accessibilityValue(Text("\(line.earned) of \(line.possible) points"))

                    if !line.isFull || showingEverything {
                        Text(ScoreAdvice.text(for: line.item))
                            .font(.callout)
                            .foregroundStyle(line.isFull ? .secondary : .primary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, 28)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)

                if line.item != score.lines.last?.item {
                    Divider()
                }
            }
        }
    }

    @ViewBuilder private func penalties(_ score: ScoreBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(score.penalties, id: \.self) { penalty in
                VStack(alignment: .leading, spacing: 6) {
                    Label {
                        Text(Self.title(for: penalty))
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .foregroundStyle(.red)

                    Text(ScoreAdvice.text(for: penalty))
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 28)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 文言

    private static func title(for rank: ScoreBreakdown.Rank) -> LocalizedStringKey {
        switch rank {
        case .s: "Rank S"
        case .a: "Rank A"
        case .b: "Rank B"
        case .c: "Rank C"
        }
    }

    private static func title(for item: ScoreBreakdown.Item) -> LocalizedStringKey {
        switch item {
        case .safeSpot: "Moved somewhere safe before the shaking"
        case .posture: "Stayed down and covered"
        case .fire: "Put the fire out afterwards"
        case .gas: "Closed the gas valve"
        case .breaker: "Turned off the breaker"
        case .exit: "Cleared the way out"
        case .shoes: "Put shoes on"
        }
    }

    private static func title(for penalty: ScoreBreakdown.Penalty) -> LocalizedStringKey {
        switch penalty {
        case .fireDuringShaking: "You went for the stove while it was still shaking."
        case .outsideDuringShaking: "You ran outside while it was still shaking."
        case .switchWhileGasLeaking: "You used an electrical switch while you could smell gas."
        }
    }
}

#Preview {
    ResultView(session: GameSession())
}
