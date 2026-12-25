import SwiftUI

struct RootView: View {
    @State private var session = GameSession()

    var body: some View {
        ZStack {
            RoomView(session: session)

            switch session.phase {
            case .notice:
                NoticeView(session: session)
            case .result:
                ResultView(session: session)
            case .daily, .warning, .shaking, .aftermath:
                HUDView(session: session)
            }
        }
    }
}

#Preview {
    RootView()
}
