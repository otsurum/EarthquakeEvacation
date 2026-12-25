import SwiftUI

/// 始める前の告知。揺れと警報音が出ることを先に伝える。
///
/// 揺れの強さを選ぶ設定は、揺れそのものを作る段（Phase 3）で足す。
struct NoticeView: View {
    let onStart: () -> Void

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

            Button(action: onStart) {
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
    }
}

#Preview {
    NoticeView(onStart: {})
}
