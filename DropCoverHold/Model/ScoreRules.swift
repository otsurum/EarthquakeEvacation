import Foundation

/// 採点。`ActionLog` と `RoomState` だけを入力に取る純粋関数。
///
/// `Entity` も `View` も参照しない。採点表の 1 行 1 行が `ScoreRulesTests` で押さえてある。
///
/// 各項目の根拠は NOTES.md に出典を書いてある。出典を挙げられない行動は加点対象に入れない。
nonisolated enum ScoreRules {
    /// ランクの境目。
    static let rankThresholds: (s: Int, a: Int, b: Int) = (90, 70, 50)

    static func score(log: ActionLog, state: RoomState) -> ScoreBreakdown {
        let lines = ScoreBreakdown.Item.allCases.map { item in
            ScoreBreakdown.Line(
                item: item, earned: earned(item, log: log, state: state), possible: item.possible)
        }
        let penalties = ScoreBreakdown.Penalty.allCases.filter { applies($0, log: log, state: state) }

        let gained = lines.reduce(0) { $0 + $1.earned }
        let lost = penalties.reduce(0) { $0 + $1.cost }
        let total = min(100, max(0, gained - lost))

        return ScoreBreakdown(
            lines: lines, penalties: penalties, total: total,
            rank: rank(total: total, health: state.health), health: state.health)
    }

    // MARK: - 加点

    private static func earned(
        _ item: ScoreBreakdown.Item, log: ActionLog, state: RoomState
    ) -> Int {
        switch item {
        case .safeSpot:
            // 揺れ始めに机の前に居たか。窓際や本棚の前は安全な場所ではない。
            state.standingAtShakingStart == .table ? item.possible : 0
        case .posture:
            // 保っていた割合に比例。揺れのあいだずっとなら満点。
            share(state.postureHeld, of: GamePhase.shaking.duration, worth: item.possible)
        case .fire:
            // 火の始末は揺れが収まってから。最中に動くのは減点のほうで見る。
            log.contains(.turnOffStove, in: .aftermath) ? item.possible : 0
        case .gas:
            log.contains(.closeGasValve, in: .aftermath) ? item.possible : 0
        case .breaker:
            log.contains(.turnOffBreaker, in: .aftermath) ? item.possible : 0
        case .exit:
            // 扉を開けるのも揺れが収まってから。身の安全の確保が先。
            log.contains(.openFrontDoor, in: .aftermath) ? item.possible : 0
        case .shoes:
            state.shoesOn ? item.possible : 0
        case .timeLeft:
            share(state.secondsLeftOnLeaving ?? 0, of: GamePhase.aftermath.duration, worth: item.possible)
        }
    }

    /// `held` が `total` に占める割合ぶんの点。四捨五入して整数にする。
    private static func share(_ held: TimeInterval, of total: TimeInterval?, worth: Int) -> Int {
        guard let total, total > 0, held.isFinite, held > 0 else { return 0 }
        return Int((min(held / total, 1) * Double(worth)).rounded())
    }

    // MARK: - 減点

    private static func applies(
        _ penalty: ScoreBreakdown.Penalty, log: ActionLog, state: RoomState
    ) -> Bool {
        switch penalty {
        case .fireDuringShaking:
            log.contains(.turnOffStove, in: .shaking)
        case .outsideDuringShaking:
            log.contains(.leave, in: .shaking)
        case .switchWhileGasLeaking:
            // においに気づいた後、元栓を閉める前にブレーカーを触ったか。
            // 閉めた後なら漏れは止まっているので咎めない。
            state.smelledGas && log.happened(.turnOffBreaker, before: .closeGasValve)
        }
    }

    // MARK: - ランク

    /// 点とランクを結ぶ。
    ///
    /// 同点なら被害の少ないほうが上、を「S は無傷のときだけ」という形にしている。
    /// 順位表のある作品ではないので、2 つの結果を較べる場面が無い。
    /// 怪我をしたことがランクに出ないと、体力を減らした意味が消える。
    private static func rank(total: Int, health: Int) -> ScoreBreakdown.Rank {
        if total >= rankThresholds.s, health == RoomState.fullHealth { return .s }
        if total >= rankThresholds.a { return .a }
        if total >= rankThresholds.b { return .b }
        return .c
    }
}
