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
        session.evacuate()
        #expect(session.phase == .result)
        #expect(session.remainingInPhase == nil, "待つ段に残り時間が出ている")
    }

    // MARK: - 揺れの強さ

    @Test func 画面の動きを抑える設定なら揺れを弱めて始める() {
        let session = GameSession()
        session.applyDefaultShakeIntensity(reduceMotion: true)
        #expect(session.shakeIntensity == GameSession.reducedShakeIntensity)
    }

    @Test func 既定では揺れは全開() {
        let session = GameSession()
        session.applyDefaultShakeIntensity(reduceMotion: false)
        #expect(session.shakeIntensity == 1)
    }

    @Test func 自分で選んだ強さは既定値で上書きされない() {
        let session = GameSession()
        session.chooseShakeIntensity(0.5)
        session.applyDefaultShakeIntensity(reduceMotion: true)
        #expect(session.shakeIntensity == 0.5, "選んだ値が設定で潰されている")

        session.applyDefaultShakeIntensity(reduceMotion: false)
        #expect(session.shakeIntensity == 0.5)
    }

    @Test func 強さは0から1に収まる() {
        let session = GameSession()
        session.chooseShakeIntensity(5)
        #expect(session.shakeIntensity == 1)
        session.chooseShakeIntensity(-3)
        #expect(session.shakeIntensity == 0)
        session.chooseShakeIntensity(.nan)
        #expect(session.shakeIntensity == 0, "壊れた値が強さに入っている")
    }

    // MARK: - 体力

    @Test func 怪我をしても動けるうちは続く() {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)

        session.takeDamage(QuakeHazard.bookshelfDamage)

        #expect(session.health == GameSession.fullHealth - QuakeHazard.bookshelfDamage)
        #expect(session.phase == .daily, "怪我をしただけで終わっている")
    }

    @Test func 体力が尽きると揺れの最中でも結果へ移る() {
        let session = GameSession()
        session.start()
        // 日常 15 秒・警報 8 秒を越えて揺れへ。
        Self.feed(session, count: 24 * 120)
        #expect(session.phase == .shaking)

        session.takeDamage(GameSession.fullHealth)

        #expect(session.health == 0)
        #expect(session.phase == .result)
        #expect(session.remainingInPhase == nil)
    }

    @Test func 体力はゼロより下へ行かない() {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)
        session.takeDamage(GameSession.fullHealth * 3)
        #expect(session.health == 0)
    }

    @Test func 被害が0以下なら何も起きない() {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)

        session.takeDamage(0)
        session.takeDamage(-50)

        #expect(session.health == GameSession.fullHealth)
        #expect(session.phase == .daily)
    }

    @Test func 待つ段では体力が尽きても段は動かない() {
        // 告知を見ているあいだに終わってしまうと、始める前に結果へ飛ぶ。
        let session = GameSession()
        session.takeDamage(GameSession.fullHealth)
        #expect(session.phase == .notice)
    }

    // MARK: - 立ち位置

    @Test func 移ると立ち位置が変わる() throws {
        let session = GameSession()
        let shelf = try #require(
            RoomLayout.standard.placedFurnishings.first { $0.furnishing == .bookshelf })

        session.move(to: shelf.standPoint)

        #expect(session.standPoint == shelf.standPoint)
    }

    @Test func やり直すと体力も立ち位置も戻る() throws {
        let session = GameSession()
        session.start()
        Self.feed(session, count: 1)
        let shelf = try #require(
            RoomLayout.standard.placedFurnishings.first { $0.furnishing == .bookshelf })
        session.move(to: shelf.standPoint)
        session.takeDamage(QuakeHazard.bookshelfDamage)

        session.restart()

        #expect(session.health == GameSession.fullHealth, "前の回の怪我が残っている")
        #expect(session.standPoint == RoomLayout.standard.initialStandPoint,
                "前の回の立ち位置が残っている")
    }
}
