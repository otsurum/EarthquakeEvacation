import SwiftUI

/// 体験の終わり。
///
/// 採点の内訳と、取りこぼした行動の解説は Phase 5 で入れる。
/// ここで行き止まりにしないよう、やり直す導線だけ先に置く。
struct ResultView: View {
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Text("That is the end of the run")
                .font(.largeTitle.bold())

            Button(action: onRestart) {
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
    ResultView(onRestart: {})
}
