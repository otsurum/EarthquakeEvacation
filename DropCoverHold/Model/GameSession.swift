import Foundation
import Observation

/// 1 回の体験ぶんの状態。
///
/// 計時は画面が描かれるたびに `tick(at:)` が呼ばれて進む。時刻そのものはここで差に直すだけで、
/// 「どれだけ数えてよいか」の判断は `Timeline` 側が持つ。
///
/// 外へ出す値を 2 つに分けてある。`phase` は段が変わったときだけ、`remainingInPhase` は毎フレーム
/// 書き換わる。`@Observable` は代入のたびに観測者を起こすので、分けておかないと残り秒が動くだけで
/// 3D の画面まで作り直しになる。
@MainActor @Observable final class GameSession {
    /// 今の段。変わったときだけ書き換える。
    private(set) var phase: GamePhase = .notice
    /// 今の段の残り。操作を待つ段では nil。毎フレーム書き換わる。
    private(set) var remainingInPhase: TimeInterval?

    @ObservationIgnored private var timeline = Timeline()
    /// 前に届いた時刻。段が変わる操作のたびに捨てて、基準点を取り直す。
    @ObservationIgnored private var lastTickDate: Date?

    /// 画面が 1 コマ描かれたことを伝える。最初の 1 回は基準点を置くだけで進まない。
    func tick(at date: Date) {
        defer { lastTickDate = date }
        guard let lastTickDate else { return }
        timeline.advance(by: date.timeIntervalSince(lastTickDate))
        publish()
    }

    /// 告知を読み終えた。
    ///
    /// ここで基準点を捨てる。告知を眺めていたあいだも画面は描かれ続けているので、
    /// 捨てずに始めると、その時間との差が日常の経過に乗って段が飛ぶ。
    func start() {
        timeline.start()
        lastTickDate = nil
        publish()
    }

    /// 玄関から出た。
    ///
    /// 移った先は操作を待つ段なので計時は止まる。基準点は次の `start()` が捨てる。
    func evacuate() {
        timeline.evacuate()
        publish()
    }

    /// 最初からやり直す。移った先は告知なので、基準点は続く `start()` が捨てる。
    func restart() {
        timeline.restart()
        publish()
    }

    /// 同じ値の代入で観測者を起こさないよう、段は変わったときだけ書く。
    private func publish() {
        if phase != timeline.phase {
            phase = timeline.phase
        }
        remainingInPhase = timeline.remainingInPhase
    }
}
