import Foundation
import Observation
import simd

/// 1 回の体験ぶんの状態。
///
/// 計時は画面が描かれるたびに `tick(at:)` が呼ばれて進む。時刻そのものはここで差に直すだけで、
/// 「どれだけ数えてよいか」の判断は `Timeline` 側が持つ。
///
/// 外へ出す値を 2 つに分けてある。`phase` は段が変わったときだけ、`remainingInPhase` は毎フレーム
/// 書き換わる。`@Observable` は代入のたびに観測者を起こすので、分けておかないと残り秒が動くだけで
/// 3D の画面まで作り直しになる。
@MainActor @Observable final class GameSession {
    /// 体力の満タン。純粋な側（`QuakeHazard` の検証など）からも見るので MainActor に縛らない。
    nonisolated static let fullHealth = 100
    /// 揺れを弱めたいときの、設定の初期値。画面の動きを抑える設定が入っていればこちら。
    nonisolated static let reducedShakeIntensity: Float = 0

    /// 今の段。変わったときだけ書き換える。
    private(set) var phase: GamePhase = .notice
    /// 今の段の残り。操作を待つ段では nil。毎フレーム書き換わる。
    private(set) var remainingInPhase: TimeInterval?
    /// 残りの体力。0 になると動けなくなる。
    private(set) var health = fullHealth
    /// 揺れの強さ（0〜1）。0 でも体験は最後まで通る。
    private(set) var shakeIntensity: Float = 1

    @ObservationIgnored private var timeline = Timeline()
    /// 前に届いた時刻。段が変わる操作のたびに捨てて、基準点を取り直す。
    @ObservationIgnored private var lastTickDate: Date?
    /// プレイヤー自身が強さを選んだか。選んだ後は既定値で上書きしない。
    @ObservationIgnored private var hasChosenShakeIntensity = false
    /// 今立っている床の位置。どこに居たかで被害が変わる。
    @ObservationIgnored private(set) var standPoint = RoomLayout.standard.initialStandPoint

    /// 今の段に入ってからの経過。毎フレーム変わるが、観測の対象にはしない。
    /// 画面に出すのは残り時間のほうで、こちらは揺れの計算に使う。
    var elapsedInPhase: TimeInterval { timeline.elapsedInPhase }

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
        health = Self.fullHealth
        standPoint = RoomLayout.standard.initialStandPoint
        publish()
    }

    /// 物の前へ移った。
    func move(to standPoint: SIMD3<Float>) {
        self.standPoint = standPoint
    }

    /// 揺れの強さをプレイヤーが選んだ。以後、既定値では上書きしない。
    func chooseShakeIntensity(_ value: Float) {
        hasChosenShakeIntensity = true
        shakeIntensity = value.isFinite ? min(max(value, 0), 1) : 0
    }

    /// 画面の動きを抑える設定に合わせて既定値を決める。選んだ後なら何もしない。
    func applyDefaultShakeIntensity(reduceMotion: Bool) {
        guard !hasChosenShakeIntensity else { return }
        shakeIntensity = reduceMotion ? Self.reducedShakeIntensity : 1
    }

    /// 被害を受けた。体力が尽きたらそこで終わる。
    func takeDamage(_ amount: Int) {
        guard amount > 0 else { return }
        health = max(0, health - amount)
        guard health == 0 else { return }
        timeline.incapacitate()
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
