import Foundation
import Testing
import simd
@testable import DropCoverHold

/// 計時の基準点。届いた時刻を経過に直す側を押さえる。
///
/// 「どれだけ数えてよいか」は `Timeline` の担当なので、ここでは
/// 「いつ基準点を置き直すか」「同じ値で観測者を起こさないか」を見る。
@MainActor @Suite struct GameSessionTests {
    private static let start = Date(timeIntervalSinceReferenceDate: 0)
    /// iPad Pro は 120Hz なので、実機で届く最短の間隔で送る。
    private static let frameStep: TimeInterval = 1.0 / 120

    /// `start` から `step` 刻みで `count` 回届いたことにする。
    private static func feed(
        _ session: GameSession, count: Int, step: TimeInterval = frameStep, from origin: Date = start
    ) {
        for tick in 0...count {
            session.tick(at: origin.addingTimeInterval(step * Double(tick)))
        }
    }

    @Test func 最初の1回は基準点を置くだけで進まない() {
        let session = GameSession()
        session.start()
        session.tick(at: Self.start)
        // 日常は 15 秒。1 回届いただけでは残りが減らない。
        #expect(session.remainingInPhase == 15)
    }

    @Test func 届いたぶんだけ残りが減る() throws {
        let session = GameSession()
        session.start()
        // 120Hz で 2 秒ぶん。
        Self.feed(session, count: 240)
        let remaining = try #require(session.remainingInPhase)
        #expect(remaining > 12.5 && remaining < 13.5, "2 秒ぶんで残りが \(remaining)")
    }

    @Test func 告知を眺めていた時間は数えない() throws {
        let session = GameSession()
        // 告知のあいだも画面は描かれ続ける。
        Self.feed(session, count: 600)
        #expect(session.phase == .notice)
        session.start()
        // 始めた直後の 1 回は、告知の最後の時刻との差になる。ここを数えてしまうと段が飛ぶ。
        session.tick(at: Self.start.addingTimeInterval(120))
        #expect(session.phase == .daily)
        #expect(session.remainingInPhase == 15, "告知を眺めていた時間が経過に入っている")
    }

    @Test func やり直して始め直すと最初から数える() throws {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 240)
        session.restart()
        #expect(session.phase == .notice)
        session.start()
        session.tick(at: Self.start.addingTimeInterval(600))
        #expect(session.remainingInPhase == 15, "やり直す前の時刻との差を数えている")
    }

    @Test func 段が進むと残りはその段のものになる() throws {
        let session = GameSession()
        session.start()
        // 日常 15 秒を越えて警報（8 秒）へ。
        Self.feed(session, count: 120 * 16)
        #expect(session.phase == .warning)
        let remaining = try #require(session.remainingInPhase)
        #expect(remaining > 6 && remaining <= 8, "警報の残りが段の長さを外れている: \(remaining)")
    }

    @Test func 止まっていた時間は数えない() throws {
        let session = GameSession()
        session.start()
        session.tick(at: Self.start)
        // 背面から戻って、1 回に 30 秒ぶんの差が乗って届く。
        session.tick(at: Self.start.addingTimeInterval(30))
        #expect(session.phase == .daily, "止まっていた時間で段が飛んでいる")
        let remaining = try #require(session.remainingInPhase)
        #expect(remaining > 14.9, "1 回で上限より多く数えている: 残り \(remaining)")
    }

    @Test func 玄関から出ると結果になる() {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 120 * 50)
        #expect(session.phase == .aftermath)
        session.move(to: .frontDoor, standPoint: RoomLayout.standard.initialStandPoint)
        session.perform(.leave)
        #expect(session.phase == .result)
        #expect(session.remainingInPhase == nil, "待つ段に残り時間が出ている")
    }

    // MARK: - 揺れの強さ

    @Test func 画面の動きを抑える設定なら揺らさずに始める() {
        let session = GameSession()
        session.applyDefaultShakeStrength(reduceMotion: true)
        #expect(session.shakeStrength == ShakeStrength.none)
        #expect(session.shakeIntensity == 0)
    }

    @Test func 既定では揺れは全開() {
        let session = GameSession()
        session.applyDefaultShakeStrength(reduceMotion: false)
        #expect(session.shakeStrength == .full)
        #expect(session.shakeIntensity == 1)
    }

    @Test func 自分で選んだ強さは既定値で上書きされない() {
        let session = GameSession()
        session.chooseShakeStrength(.gentle)

        session.applyDefaultShakeStrength(reduceMotion: true)
        #expect(session.shakeStrength == .gentle, "選んだ値が設定で潰されている")

        session.applyDefaultShakeStrength(reduceMotion: false)
        #expect(session.shakeStrength == .gentle)
    }

    @Test func 選んだ段がそのまま振れ幅に出る() {
        let session = GameSession()
        for strength in ShakeStrength.allCases {
            session.chooseShakeStrength(strength)
            #expect(session.shakeIntensity == strength.intensity)
        }
    }

    // MARK: - 体力

    @Test func 怪我をしても動けるうちは続く() {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)

        session.takeDamage(QuakeHazard.bookshelfDamage)

        #expect(session.health == RoomState.fullHealth - QuakeHazard.bookshelfDamage)
        #expect(session.phase == .daily, "怪我をしただけで終わっている")
    }

    @Test func 体力が尽きると揺れの最中でも結果へ移る() {
        let session = GameSession()
        session.start()
        // 日常 15 秒・警報 8 秒を越えて揺れへ。
        Self.feed(session, count: 24 * 120)
        #expect(session.phase == .shaking)

        session.takeDamage(RoomState.fullHealth)

        #expect(session.health == 0)
        #expect(session.phase == .result)
        #expect(session.remainingInPhase == nil)
    }

    @Test func 体力はゼロより下へ行かない() {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)
        session.takeDamage(RoomState.fullHealth * 3)
        #expect(session.health == 0)
    }

    @Test func 被害が0以下なら何も起きない() {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)

        session.takeDamage(0)
        session.takeDamage(-50)

        #expect(session.health == RoomState.fullHealth)
        #expect(session.phase == .daily)
    }

    @Test func 待つ段では体力が尽きても段は動かない() {
        // 告知を見ているあいだに終わってしまうと、始める前に結果へ飛ぶ。
        let session = GameSession()
        session.takeDamage(RoomState.fullHealth)
        #expect(session.phase == .notice)
    }

    // MARK: - 立ち位置

    @Test func 移ると立ち位置が変わる() throws {
        let session = GameSession()
        let shelf = try #require(
            RoomLayout.standard.placedFurnishings.first { $0.furnishing == .bookshelf })

        session.move(to: .bookshelf, standPoint: shelf.standPoint)

        #expect(session.standPoint == shelf.standPoint)
    }

    @Test func やり直すと体力も立ち位置も戻る() throws {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)
        let shelf = try #require(
            RoomLayout.standard.placedFurnishings.first { $0.furnishing == .bookshelf })
        session.move(to: .bookshelf, standPoint: shelf.standPoint)
        session.takeDamage(QuakeHazard.bookshelfDamage)

        session.restart()

        #expect(session.health == RoomState.fullHealth, "前の回の怪我が残っている")
        #expect(session.standPoint == RoomLayout.standard.initialStandPoint,
                "前の回の立ち位置が残っている")
    }

    // MARK: - 行動

    /// `phase` まで進めた session。段に入ったときの処理も通る。
    private static func reached(_ phase: GamePhase) -> GameSession {
        let session = GameSession()
        session.start()
        var tick = 0
        session.tick(at: start)
        while session.phase != phase, session.phase != .result, tick < 60 * 120 {
            tick += 1
            session.tick(at: start.addingTimeInterval(frameStep * Double(tick)))
        }
        return session
    }

    @Test func 揺れに入ると立っていた場所が控えられる() throws {
        let session = GameSession()
        let table = try #require(
            RoomLayout.standard.placedFurnishings.first { $0.furnishing == .table })
        session.start()
        session.move(to: .table, standPoint: table.standPoint)

        // 日常 15 秒・警報 8 秒を越えて揺れへ。
        Self.feed(session, count: 24 * 120)

        #expect(session.phase == .shaking)
        #expect(session.room.standingAtShakingStart == .table)
    }

    @Test func 揺れが始まった後で動いても控えは変わらない() throws {
        let session = Self.reached(.shaking)
        let stove = try #require(
            RoomLayout.standard.placedFurnishings.first { $0.furnishing == .stove })

        session.move(to: .stove, standPoint: stove.standPoint)

        #expect(session.room.standingAtShakingStart == nil, "揺れ始めの位置が上書きされている")
    }

    @Test func 揺れが収まるとガスのにおいに気づく() {
        let session = Self.reached(.aftermath)
        #expect(session.room.smelledGas)
        #expect(session.room.gasLeaking)
    }

    @Test func 元栓を閉めると漏れが止まる() {
        let session = Self.reached(.aftermath)
        session.move(to: .gasValve, standPoint: .zero)

        session.perform(.closeGasValve)

        #expect(session.room.gasValveClosed)
        #expect(!session.room.gasLeaking)
        #expect(session.room.smelledGas, "においに気づいた事実まで消えている")
    }

    @Test func 出来ない行動は何も起こさない() {
        let session = Self.reached(.aftermath)
        // コンロの前に居ないので火は消せない。
        session.perform(.turnOffStove)

        #expect(session.room.stoveOn)
        #expect(session.log.entries.isEmpty, "出来ない行動が記録されている")
    }

    @Test func 済んだ行動は二度出てこない() {
        let session = Self.reached(.aftermath)
        session.move(to: .stove, standPoint: .zero)
        #expect(session.availableActions == [.turnOffStove])

        session.perform(.turnOffStove)

        #expect(session.availableActions.isEmpty)
        #expect(session.log.entries.count == 1)
    }

    @Test func 姿勢を保った時間は揺れのあいだだけ数える() {
        // 揺れの前に構えても数えない。
        let early = GameSession()
        early.start()
        early.setHoldingPosture(true)
        Self.feed(early, count: 10 * 120)
        #expect(early.phase == .daily || early.phase == .warning)
        #expect(early.room.postureHeld == 0, "揺れの前から数えている")

        // 揺れのあいだは数える。
        let session = Self.reached(.shaking)
        session.setHoldingPosture(true)
        let held = session.room.postureHeld
        Self.feed(session, count: 120, from: Self.start.addingTimeInterval(3600))
        #expect(session.room.postureHeld > held, "揺れのあいだなのに数えていない")
    }

    @Test func 姿勢を取っていなければ数えない() {
        let session = Self.reached(.shaking)
        session.setHoldingPosture(false)

        Self.feed(session, count: 120, from: Self.start.addingTimeInterval(3600))

        #expect(session.room.postureHeld == 0)
    }

    @Test func 揺れが収まると姿勢は解ける() {
        let session = Self.reached(.shaking)
        session.setHoldingPosture(true)

        Self.feed(session, count: 26 * 120)

        #expect(session.phase == .aftermath)
        #expect(!session.holdingPosture, "揺れが収まっても構えたままになっている")
    }

    @Test func 揺れの後に出ると結果へ移る() {
        let session = Self.reached(.aftermath)
        session.move(to: .frontDoor, standPoint: .zero)

        session.perform(.leave)

        #expect(session.phase == .result)
        #expect(session.log.contains(.leave, in: .aftermath))
    }

    @Test func 揺れの最中に結果へ抜けると姿勢が解ける() {
        // 結果の段では計時係が外れるので、ここで解いておかないと
        // 結果の裏の部屋で沈んだままになる。
        for ending in ["飛び出す", "体力が尽きる"] {
            let session = Self.reached(.shaking)
            session.setHoldingPosture(true)
            #expect(session.holdingPosture)

            if ending == "飛び出す" {
                session.move(to: .frontDoor, standPoint: .zero)
                session.perform(.leave)
            } else {
                session.takeDamage(RoomState.fullHealth)
            }

            #expect(session.phase == .result, "\(ending) で結果へ移っていない")
            #expect(!session.holdingPosture, "\(ending) で姿勢が解けていない")
        }
    }

    @Test func 揺れの最中に飛び出した段が控えられる() {
        // 出られなくすると、この戒めを体験する道がどこにも無くなる。
        // 出られはするが、減点の判定に使えるよう段を控える。
        let session = Self.reached(.shaking)
        session.move(to: .frontDoor, standPoint: .zero)

        session.perform(.leave)

        #expect(session.phase == .result)
        #expect(session.log.contains(.leave, in: .shaking))
        #expect(!session.log.contains(.leave, in: .aftermath))
    }

    @Test func 告知と結果の段では何も出来ない() {
        // 体験が止まっているあいだに点が動かないこと。
        let session = GameSession()
        session.move(to: .frontDoor, standPoint: .zero)
        #expect(session.phase == .notice)
        #expect(session.availableActions.isEmpty)

        session.perform(.putOnShoes)
        #expect(!session.room.shoesOn, "告知を見ているあいだに靴を履けてしまう")
    }

    @Test func やり直すと行動も部屋も元に戻る() {
        let session = Self.reached(.aftermath)
        session.move(to: .stove, standPoint: .zero)
        session.perform(.turnOffStove)

        session.restart()

        #expect(session.room == RoomState(), "部屋が前の回のまま残っている")
        #expect(session.log.entries.isEmpty, "前の回の行動が残っている")
        #expect(session.standingAt == nil)
        #expect(session.score.total == 0)
    }
}
