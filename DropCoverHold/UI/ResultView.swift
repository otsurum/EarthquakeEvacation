import SwiftUI

/// 体験の終わり。
///
/// 採点の内訳と、取りこぼした行動の解説は Phase 5 で入れる。
/// ここで行き止まりにしないよう、やり直す導線だけ先に置く。
struct ResultView: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 24) {
            Text("That is the end of the run")
                .font(.largeTitle.bold())

            if session.health == 0 {
                // 黙って終わると、何がいけなかったのか分からないまま終わる。
                //
                // 「壁を背にした家具は前方に倒れる」「家具の高さ分だけ離れる」は
                // 消防庁 地震防災マニュアル（`QuakeHazard.fallDirection(of:)` に出典）。
                // 「揺れる前に」離れると書いているのは、揺れの最中に動くほうが危険だから。
                // USGS と ShakeOut は揺れている最中の移動を勧めていない（FEMA は数歩なら可)。
                // NOTES.md に出典。
                VStack(spacing: 8) {
                    Label("Unable to move", systemImage: "figure.fall")
                        .font(.title3.bold())
                    Text("The bookshelf came down on you. Tall furniture topples towards the room, so move away from it before the shaking starts.")
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 520)
                }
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial)
    }
}

#Preview {
    ResultView(session: GameSession())
}
