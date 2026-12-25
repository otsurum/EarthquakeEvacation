import Foundation
import Testing
@testable import DropCoverHold

/// 採点表の 1 行ずつ。ここが成果物の本体なので、項目ごとに独立して確かめる。
@Suite struct ScoreRulesTests {
    /// 何もしなかった回。ここから 1 つずつ足して、その項目だけが動くことを見る。
    private var nothing: (log: ActionLog, state: RoomState) { (ActionLog(), RoomState()) }

    private func earned(_ item: ScoreBreakdown.Item, log: ActionLog, state: RoomState) throws -> Int {
        let breakdown = ScoreRules.score(log: log, state: state)
        return try #require(breakdown.lines.first { $0.item == item }).earned
    }

    // MARK: - 項目の作り

    @Test func 加点の満点は合わせて百点() {
        #expect(ScoreBreakdown.Item.allCases.reduce(0) { $0 + $1.possible } == 100)
    }

    @Test func 身の安全の確保が全体の半分を占める() {
        // 他のどの行動よりも先、という重みづけが点数に出ていること。
        let safety = ScoreBreakdown.Item.safeSpot.possible + ScoreBreakdown.Item.posture.possible
        #expect(safety == 50)
    }

    @Test func 内訳は決めた順に並ぶ() {
        let breakdown = ScoreRules.score(log: ActionLog(), state: RoomState())
        #expect(breakdown.lines.map(\.item) == ScoreBreakdown.Item.allCases)
    }

    @Test func どの項目にも満点がある() {
        for item in ScoreBreakdown.Item.allCases {
            #expect(item.possible > 0)
        }
    }

    // MARK: - 何もしなかったとき

    @Test func 何もしなければ零点() {
        let breakdown = ScoreRules.score(log: nothing.log, state: nothing.state)
        #expect(breakdown.total == 0)
        #expect(breakdown.penalties.isEmpty)
        for line in breakdown.lines {
            #expect(line.earned == 0, "\(line.item) が何もせずに入っている")
        }
    }

    // MARK: - 揺れる前に安全な場所へ（20）

    @Test func 揺れ始めに机の前なら満点() throws {
        var state = nothing.state
        state.standingAtShakingStart = .table
        #expect(try earned(.safeSpot, log: nothing.log, state: state) == 20)
    }

    @Test func 机以外の前は安全な場所ではない() throws {
        for furnishing in RoomLayout.Furnishing.allCases where furnishing != .table {
            var state = nothing.state
            state.standingAtShakingStart = furnishing
            #expect(try earned(.safeSpot, log: nothing.log, state: state) == 0,
                    "\(furnishing) の前が安全な場所として扱われている")
        }
    }

    @Test func どこにも寄っていなければ加点なし() throws {
        var state = nothing.state
        state.standingAtShakingStart = nil
        #expect(try earned(.safeSpot, log: nothing.log, state: state) == 0)
    }

    // MARK: - 揺れの間の姿勢（30）

    @Test func 姿勢を保ち切れば満点() throws {
        let shaking = try #require(GamePhase.shaking.duration)
        var state = nothing.state
        state.postureHeld = shaking
        #expect(try earned(.posture, log: nothing.log, state: state) == 30)
    }

    @Test func 姿勢の点は保った割合に比例する() throws {
        let shaking = try #require(GamePhase.shaking.duration)
        var state = nothing.state

        state.postureHeld = shaking / 2
        #expect(try earned(.posture, log: nothing.log, state: state) == 15)

        state.postureHeld = shaking / 5
        #expect(try earned(.posture, log: nothing.log, state: state) == 6)
    }

    @Test func 姿勢を保たなければ加点なし() throws {
        var state = nothing.state
        state.postureHeld = 0
        #expect(try earned(.posture, log: nothing.log, state: state) == 0)
    }

    @Test func 揺れより長く保っても満点どまり() throws {
        let shaking = try #require(GamePhase.shaking.duration)
        var state = nothing.state
        state.postureHeld = shaking * 3
        #expect(try earned(.posture, log: nothing.log, state: state) == 30)
    }

    @Test func 壊れた時間では姿勢の点が付かない() throws {
        for held in [Double.nan, .infinity, -5] {
            var state = nothing.state
            state.postureHeld = held
            #expect(try earned(.posture, log: nothing.log, state: state) == 0,
                    "\(held) で点が入っている")
        }
    }

    // MARK: - 火の始末（10）／ガス（10）／ブレーカー（10）／出口（10）

    @Test func 揺れの後の始末はそれぞれ満点になる() throws {
        let cases: [(PlayerAction, ScoreBreakdown.Item)] = [
            (.turnOffStove, .fire),
            (.closeGasValve, .gas),
            (.turnOffBreaker, .breaker),
            (.openFrontDoor, .exit),
        ]
        for (action, item) in cases {
            var log = nothing.log
            log.record(action, in: .aftermath)
            #expect(try earned(item, log: log, state: nothing.state) == item.possible,
                    "\(action) が \(item) の加点にならない")
        }
    }

    @Test func 揺れの後でなければ始末の加点は付かない() throws {
        let cases: [(PlayerAction, ScoreBreakdown.Item)] = [
            (.turnOffStove, .fire),
            (.closeGasValve, .gas),
            (.turnOffBreaker, .breaker),
            (.openFrontDoor, .exit),
        ]
        for (action, item) in cases {
            for phase in [GamePhase.daily, .warning, .shaking] {
                var log = nothing.log
                log.record(action, in: phase)
                #expect(try earned(item, log: log, state: nothing.state) == 0,
                        "\(phase) の \(action) で \(item) に点が入っている")
            }
        }
    }

    @Test func 始末はそれぞれ別の項目に効く() throws {
        // 1 つやっただけで他の項目まで埋まらないこと。
        var log = nothing.log
        log.record(.turnOffStove, in: .aftermath)
        #expect(try earned(.gas, log: log, state: nothing.state) == 0)
        #expect(try earned(.breaker, log: log, state: nothing.state) == 0)
        #expect(try earned(.exit, log: log, state: nothing.state) == 0)
    }

    // MARK: - 靴（5）

    @Test func 靴を履いていれば満点() throws {
        var state = nothing.state
        state.shoesOn = true
        #expect(try earned(.shoes, log: nothing.log, state: state) == 5)
    }

    @Test func 靴を履いていなければ加点なし() throws {
        #expect(try earned(.shoes, log: nothing.log, state: nothing.state) == 0)
    }

    // MARK: - 残り時間（5）

    @Test func 早く出るほど残り時間の点が高い() throws {
        let aftermath = try #require(GamePhase.aftermath.duration)
        var state = nothing.state

        state.secondsLeftOnLeaving = aftermath
        #expect(try earned(.timeLeft, log: nothing.log, state: state) == 5)

        state.secondsLeftOnLeaving = aftermath / 2
        #expect(try earned(.timeLeft, log: nothing.log, state: state) == 3)

        state.secondsLeftOnLeaving = 0
        #expect(try earned(.timeLeft, log: nothing.log, state: state) == 0)
    }

    @Test func 出なかったなら残り時間の点は付かない() throws {
        var state = nothing.state
        state.secondsLeftOnLeaving = nil
        #expect(try earned(.timeLeft, log: nothing.log, state: state) == 0)
    }

    // MARK: - 減点

    @Test func 揺れの最中に火を消しに行くと十五点引かれる() {
        var log = nothing.log
        log.record(.turnOffStove, in: .shaking)
        let breakdown = ScoreRules.score(log: log, state: nothing.state)

        #expect(breakdown.penalties == [.fireDuringShaking])
        #expect(ScoreBreakdown.Penalty.fireDuringShaking.cost == 15)
    }

    @Test func 揺れの最中に外へ飛び出すと二十点引かれる() {
        var log = nothing.log
        log.record(.leave, in: .shaking)
        let breakdown = ScoreRules.score(log: log, state: nothing.state)

        #expect(breakdown.penalties == [.outsideDuringShaking])
        #expect(ScoreBreakdown.Penalty.outsideDuringShaking.cost == 20)
    }

    @Test func 揺れの後に出るのは減点にならない() {
        var log = nothing.log
        log.record(.leave, in: .aftermath)
        #expect(ScoreRules.score(log: log, state: nothing.state).penalties.isEmpty)
    }

    @Test func においに気づいたまま先にブレーカーを触ると二十点引かれる() {
        var state = nothing.state
        state.smelledGas = true
        var log = nothing.log
        log.record(.turnOffBreaker, in: .aftermath)

        let breakdown = ScoreRules.score(log: log, state: state)
        #expect(breakdown.penalties.contains(.switchWhileGasLeaking))
        #expect(ScoreBreakdown.Penalty.switchWhileGasLeaking.cost == 20)
    }

    @Test func 元栓を閉めてからブレーカーなら咎められない() {
        var state = nothing.state
        state.smelledGas = true
        state.gasValveClosed = true
        var log = nothing.log
        log.record(.closeGasValve, in: .aftermath)
        log.record(.turnOffBreaker, in: .aftermath)

        let breakdown = ScoreRules.score(log: log, state: state)
        #expect(!breakdown.penalties.contains(.switchWhileGasLeaking))
        #expect(breakdown.total == 20, "順を守ったのに加点が入っていない")
    }

    @Test func 元栓を閉めてもブレーカーが先なら咎められる() {
        // 後から閉めても、触った時点では漏れていた。
        var state = nothing.state
        state.smelledGas = true
        state.gasValveClosed = true
        var log = nothing.log
        log.record(.turnOffBreaker, in: .aftermath)
        log.record(.closeGasValve, in: .aftermath)

        #expect(ScoreRules.score(log: log, state: state).penalties.contains(.switchWhileGasLeaking))
    }

    @Test func においに気づいていなければブレーカーは咎められない() {
        var state = nothing.state
        state.smelledGas = false
        var log = nothing.log
        log.record(.turnOffBreaker, in: .aftermath)

        #expect(!ScoreRules.score(log: log, state: state).penalties.contains(.switchWhileGasLeaking))
    }

    @Test func 減点は重なる() {
        var state = nothing.state
        state.smelledGas = true
        var log = nothing.log
        log.record(.turnOffStove, in: .shaking)
        log.record(.leave, in: .shaking)
        log.record(.turnOffBreaker, in: .aftermath)

        #expect(ScoreRules.score(log: log, state: state).penalties.count == 3)
    }

    // MARK: - 合計

    @Test func 全部やれば百点() throws {
        let shaking = try #require(GamePhase.shaking.duration)
        let aftermath = try #require(GamePhase.aftermath.duration)

        var state = RoomState()
        state.standingAtShakingStart = .table
        state.postureHeld = shaking
        state.shoesOn = true
        state.smelledGas = true
        state.gasValveClosed = true
        state.secondsLeftOnLeaving = aftermath

        var log = ActionLog()
        log.record(.closeGasValve, in: .aftermath)
        log.record(.turnOffStove, in: .aftermath)
        log.record(.turnOffBreaker, in: .aftermath)
        log.record(.openFrontDoor, in: .aftermath)
        log.record(.putOnShoes, in: .aftermath)
        log.record(.leave, in: .aftermath)

        let breakdown = ScoreRules.score(log: log, state: state)
        #expect(breakdown.total == 100)
        #expect(breakdown.penalties.isEmpty)
        #expect(breakdown.rank == .s)
        let everyLineFull = breakdown.lines.allSatisfy { $0.isFull }
        #expect(everyLineFull, "満点のはずなのに埋まっていない項目がある")
    }

    @Test func 合計は零を下回らない() {
        var state = nothing.state
        state.smelledGas = true
        var log = nothing.log
        log.record(.turnOffStove, in: .shaking)
        log.record(.leave, in: .shaking)
        log.record(.turnOffBreaker, in: .aftermath)

        // 減点だけで 55 点。加点はブレーカーの 10 点のみ。
        #expect(ScoreRules.score(log: log, state: state).total == 0)
    }

    @Test func 合計は百を超えない() throws {
        let shaking = try #require(GamePhase.shaking.duration)
        var state = RoomState()
        state.standingAtShakingStart = .table
        state.postureHeld = shaking * 10
        state.shoesOn = true
        state.secondsLeftOnLeaving = 10_000

        var log = ActionLog()
        for action in PlayerAction.allCases {
            log.record(action, in: .aftermath)
            log.record(action, in: .aftermath)
        }
        #expect(ScoreRules.score(log: log, state: state).total <= 100)
    }

    // MARK: - ランク

    @Test func ランクは点の境目で変わる() throws {
        // 境目ちょうどと、その 1 つ下。どちらも押さえる。
        let cases: [(Int, ScoreBreakdown.Rank)] = [
            (100, .s), (90, .s), (89, .a), (70, .a), (69, .b), (50, .b), (49, .c), (0, .c),
        ]
        for (total, expected) in cases {
            #expect(try rank(forTotal: total) == expected, "\(total) 点のランクが違う")
        }
    }

    @Test func 怪我をしているとSにはならない() throws {
        // 順位表が無いので、被害の少なさを「S は無傷のときだけ」という形で効かせている。
        #expect(try breakdown(forTotal: 100, health: RoomState.fullHealth).rank == .s)
        #expect(try breakdown(forTotal: 100, health: RoomState.fullHealth - 1).rank == .a)
    }

    @Test func 内訳は残った体力を持っている() {
        var state = nothing.state
        state.health = 40
        #expect(ScoreRules.score(log: nothing.log, state: state).health == 40)
    }

    // MARK: - 組み立ての助け

    /// ちょうど `total` 点になる結果を作る。
    ///
    /// 大きい項目から、はみ出さないものだけ積む。端数は姿勢の時間で合わせる
    /// （保った割合 n/30 がそのまま n 点になるので、1 点刻みで作れる）。
    private func breakdown(
        forTotal total: Int, health: Int = RoomState.fullHealth
    ) throws -> ScoreBreakdown {
        var state = RoomState()
        state.health = health
        var log = ActionLog()
        var remaining = total

        for action in [
            PlayerAction.turnOffStove, .closeGasValve, .turnOffBreaker, .openFrontDoor,
        ] where remaining >= 10 {
            log.record(action, in: .aftermath)
            remaining -= 10
        }
        if remaining >= ScoreBreakdown.Item.safeSpot.possible {
            state.standingAtShakingStart = .table
            remaining -= ScoreBreakdown.Item.safeSpot.possible
        }
        if remaining >= ScoreBreakdown.Item.shoes.possible {
            state.shoesOn = true
            remaining -= ScoreBreakdown.Item.shoes.possible
        }
        if remaining >= ScoreBreakdown.Item.timeLeft.possible {
            state.secondsLeftOnLeaving = GamePhase.aftermath.duration
            remaining -= ScoreBreakdown.Item.timeLeft.possible
        }

        let posture = ScoreBreakdown.Item.posture.possible
        try #require(remaining <= posture, "\(total) 点は姿勢の端数では作れない")
        state.postureHeld = try #require(GamePhase.shaking.duration)
            * Double(remaining) / Double(posture)

        let result = ScoreRules.score(log: log, state: state)
        try #require(result.total == total, "目当ての点を作れていない")
        return result
    }

    /// ちょうど `total` 点の結果のランク。
    private func rank(forTotal total: Int) throws -> ScoreBreakdown.Rank {
        try breakdown(forTotal: total).rank
    }
}
