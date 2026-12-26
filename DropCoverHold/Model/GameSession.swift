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
    /// 今の段。変わったときだけ書き換える。
    private(set) var phase: GamePhase = .notice
    /// 今の段の残り。操作を待つ段では nil。毎フレーム書き換わる。
    private(set) var remainingInPhase: TimeInterval?
    /// 部屋とプレイヤーの今の有り様。画面に出すのも採点に渡すのもこれ。
    private(set) var room = RoomState()
    /// 身を守る姿勢でいるか。
    private(set) var holdingPosture = false
    /// 揺れの強さの段。`none` でも体験は最後まで通る。
    private(set) var shakeStrength: ShakeStrength = .full

    /// 振れ幅に掛かる倍率。
    var shakeIntensity: Float { shakeStrength.intensity }

    @ObservationIgnored private var timeline = Timeline()
    /// 前に届いた時刻。段が変わる操作のたびに捨てて、基準点を取り直す。
    @ObservationIgnored private var lastTickDate: Date?
    /// プレイヤー自身が強さを選んだか。選んだ後は既定値で上書きしない。
    @ObservationIgnored private var hasChosenShakeStrength = false
    /// 今立っている床の位置。どこに居たかで被害が変わる。
    @ObservationIgnored private(set) var standPoint = RoomLayout.standard.initialStandPoint
    /// 今どの物の前に立っているか。始めはどこでもない。
    @ObservationIgnored private(set) var standingAt: RoomLayout.Furnishing?
    /// 起きた行動。観測はしない。画面に出すのは `room` のほう。
    @ObservationIgnored private(set) var log = ActionLog()

    /// 今の段に入ってからの経過。毎フレーム変わるが、観測の対象にはしない。
    /// 画面に出すのは残り時間のほうで、こちらは揺れの計算に使う。
    var elapsedInPhase: TimeInterval { timeline.elapsedInPhase }

    /// 残りの体力。
    var health: Int { room.health }

    /// 今いる場所で出来ること。済んだものは落とす。
    var availableActions: [PlayerAction] {
        PlayerAction.available(at: standingAt, during: phase).filter { !isDone($0) }
    }

    /// 今の採点。結果画面が読む。
    var score: ScoreBreakdown { ScoreRules.score(log: log, state: room) }

    /// 画面が 1 コマ描かれたことを伝える。最初の 1 回は基準点を置くだけで進まない。
    /// 実際に数えた秒を返す。画面の側の動きも、同じ刻みで進めるために使う。
    @discardableResult
    func tick(at date: Date) -> TimeInterval {
        defer { lastTickDate = date }
        guard let lastTickDate else { return 0 }

        let wasShaking = timeline.phase == .shaking
        let counted = timeline.advance(by: date.timeIntervalSince(lastTickDate))
        // 姿勢を保っていた時間は、計時が数えたぶんだけ足す。時刻の差をそのまま足さない。
        // 段をまたいだコマは数えない。取りこぼすのは 1 コマぶんで、甘く付けるよりはよい。
        if wasShaking, holdingPosture, timeline.phase == .shaking {
            room.postureHeld += counted
        }
        publish()
        return counted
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

    /// 最初からやり直す。移った先は告知なので、基準点は続く `start()` が捨てる。
    func restart() {
        timeline.restart()
        room = RoomState()
        log = ActionLog()
        holdingPosture = false
        standPoint = RoomLayout.standard.initialStandPoint
        standingAt = nil
        publish()
    }

    /// 物の前へ移った。
    func move(to furnishing: RoomLayout.Furnishing, standPoint: SIMD3<Float>) {
        self.standPoint = standPoint
        standingAt = furnishing
    }

    /// 身を守る姿勢を取る／やめる。揺れの最中だけ数える。
    func setHoldingPosture(_ holding: Bool) {
        holdingPosture = holding
    }

    /// 行動する。出来ないものは何も起こさない。
    func perform(_ action: PlayerAction) {
        guard availableActions.contains(action) else { return }
        log.record(action, in: phase)

        switch action {
        case .turnOffStove: room.stoveOn = false
        case .closeGasValve: room.gasValveClosed = true
        case .turnOffBreaker: room.breakerOn = false
        case .openFrontDoor: room.frontDoorOpen = true
        case .putOnShoes: room.shoesOn = true
        case .leave: leave()
        }
    }

    /// 玄関を出る。
    private func leave() {
        timeline.evacuate()
        publish()
    }

    /// その行動がもう済んでいるか。
    private func isDone(_ action: PlayerAction) -> Bool {
        switch action {
        case .turnOffStove: !room.stoveOn
        case .closeGasValve: room.gasValveClosed
        case .turnOffBreaker: !room.breakerOn
        case .openFrontDoor: room.frontDoorOpen
        case .putOnShoes: room.shoesOn
        case .leave: phase == .result
        }
    }

    /// 揺れの強さをプレイヤーが選んだ。以後、既定値では上書きしない。
    func chooseShakeStrength(_ strength: ShakeStrength) {
        hasChosenShakeStrength = true
        shakeStrength = strength
    }

    /// 画面の動きを抑える設定に合わせて既定値を決める。選んだ後なら何もしない。
    func applyDefaultShakeStrength(reduceMotion: Bool) {
        guard !hasChosenShakeStrength else { return }
        shakeStrength = reduceMotion ? .none : .full
    }

    /// 被害を受けた。体力が尽きたらそこで終わる。
    func takeDamage(_ amount: Int) {
        guard amount > 0 else { return }
        room.health = max(0, room.health - amount)
        guard room.health == 0 else { return }
        timeline.incapacitate()
        publish()
    }

    /// 段に入ったときの一度きりの処理。
    ///
    /// 立っていた場所の控えは、ここでしか取れない。揺れが始まった後では動けてしまう。
    private func enter(_ phase: GamePhase) {
        switch phase {
        case .shaking:
            room.standingAtShakingStart = standingAt
        case .aftermath:
            // 揺れが収まるとガスのにおいに気づく。以後、電気のスイッチには触らない。
            room.smelledGas = true
            holdingPosture = false
        case .result:
            // 揺れの最中に飛び出した回と、体力が尽きた回はここを直に通る。
            // 解いておかないと、結果の裏の部屋で姿勢を保ったままになる。
            holdingPosture = false
        case .notice, .daily, .warning:
            break
        }
    }

    /// 同じ値の代入で観測者を起こさないよう、段は変わったときだけ書く。
    private func publish() {
        if phase != timeline.phase {
            enter(timeline.phase)
            phase = timeline.phase
        }
        remainingInPhase = timeline.remainingInPhase
    }
}
