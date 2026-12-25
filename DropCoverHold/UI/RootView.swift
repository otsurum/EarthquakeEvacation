import SwiftUI

struct RootView: View {
    @State private var session = GameSession()

    var body: some View {
        ZStack {
            RoomView(session: session)

            switch session.phase {
            case .notice:
                NoticeView(onStart: session.start)
            case .result:
                ResultView(onRestart: session.restart)
            case .daily, .warning, .shaking, .aftermath:
                HUDView(session: session)
            }

            ticker
        }
    }

    /// 計時を進める係。
    ///
    /// 画面が 1 コマ描かれるごとに 1 回届く。背面に回れば届かなくなり、そのあいだは進まない。
    /// 時刻の差を数えてよい量は `Timeline` が決めるので、ここでは時刻を渡すだけにする。
    /// 操作を待つ段では載せない。
    @ViewBuilder private var ticker: some View {
        if session.phase.duration != nil {
            TimelineView(.animation) { context in
                Color.clear
                    .onChange(of: context.date, initial: true) { _, date in
                        session.tick(at: date)
                    }
            }
            .allowsHitTesting(false)
        }
    }
}

#Preview {
    RootView()
}
