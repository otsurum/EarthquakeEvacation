import Foundation
import Testing
@testable import DropCoverHold

/// 段の進み方。境界は、またぐ側に余白を足して確かめる（同じ値で踏むと丸めで通ってしまう）。
@Suite struct TimelineTests {
    /// 実機で届く間隔の目安。これを 1 回ぶんとして送る。
    private static let frameStep: TimeInterval = 1.0 / 60

    /// `step` ずつ、合わせて `seconds` ぶん届いたことにする。
    private static func advanced(
        _ timeline: Timeline, bySeconds seconds: TimeInterval, step: TimeInterval = frameStep
    ) -> Timeline {
        var timeline = timeline
        var sent: TimeInterval = 0
        while sent < seconds {
            timeline.advance(by: step)
            sent += step
        }
        return timeline
    }

    private static func started() -> Timeline {
        var timeline = Timeline()
        timeline.start()
        return timeline
    }

    // MARK: - 全体の長さ

    @Test func 通しで3分に収まる() {
        let total = GamePhase.allCases.compactMap(\.duration).reduce(0, +)
        #expect(total == 123)
        #expect(total < 180, "公式要件の 3 分を超えている: \(total) 秒")
    }

    @Test func 操作を待つ段だけが長さを持たない() {
        #expect(GamePhase.notice.duration == nil)
        #expect(GamePhase.result.duration == nil)
        for phase in GamePhase.allCases where phase != .notice && phase != .result {
            #expect(phase.duration != nil, "\(phase) に長さが無い")
        }
    }

    @Test func 長さを持つ段は1回ぶんより十分に長い() {
        // 1 回の更新で段を飛び越えないこと。飛び越えると進み方が入力の間隔に左右される。
        for phase in GamePhase.allCases {
            guard let duration = phase.duration else { continue }
            #expect(duration > Timeline.maximumStep * 10, "\(phase) が短すぎる: \(duration) 秒")
        }
    }

    // MARK: - 操作で動く段

    @Test func 告知のあいだは時間で動かない() {
        let timeline = Self.advanced(Timeline(), bySeconds: 30)
        #expect(timeline.phase == .notice, "告知が時間で流れてしまう")
        #expect(timeline.elapsedInPhase == 0, "待っているだけの段で経過が溜まっている")
    }

    @Test func 始めると日常に入る() {
        #expect(Self.started().phase == .daily)
    }

    @Test func 結果のあいだは時間で動かない() {
        var timeline = Self.advanced(Self.started(), bySeconds: 50)
        #expect(timeline.phase == .aftermath)
        timeline.evacuate()
        let afterwards = Self.advanced(timeline, bySeconds: 30)
        #expect(afterwards.phase == .result)
    }

    // MARK: - 段の移り変わり

    @Test func 触らなければ順に最後まで進む() {
        var timeline = Self.started()
        var seen: [GamePhase] = [timeline.phase]
        timeline = Self.advanced(timeline, bySeconds: 16)
        seen.append(timeline.phase)
        timeline = Self.advanced(timeline, bySeconds: 9)
        seen.append(timeline.phase)
        timeline = Self.advanced(timeline, bySeconds: 26)
        seen.append(timeline.phase)
        timeline = Self.advanced(timeline, bySeconds: 76)
        seen.append(timeline.phase)
        #expect(seen == [.daily, .warning, .shaking, .aftermath, .result])
    }

    @Test func 段の境界の手前では進まない() {
        // 日常は 15 秒。14 秒では越えない（余白 1 秒）。
        let timeline = Self.advanced(Self.started(), bySeconds: 14)
        #expect(timeline.phase == .daily, "境界より手前で次の段に入っている")
    }

    @Test func 段が変わると経過は数え直す() {
        let timeline = Self.advanced(Self.started(), bySeconds: 16)
        #expect(timeline.phase == .warning)
        // 15 秒の段を 16 秒ぶんで越えたので、次の段の経過は 1 秒前後に収まる。
        #expect(timeline.elapsedInPhase < 2, "前の段の経過を持ち越している: \(timeline.elapsedInPhase)")
    }

    @Test func 残り時間は段ごとに数える() throws {
        var timeline = Self.started()
        #expect(try #require(timeline.remainingInPhase) > 14)
        timeline = Self.advanced(timeline, bySeconds: 16)
        let remaining = try #require(timeline.remainingInPhase)
        #expect(remaining > 6 && remaining <= 8, "警報の残りが段の長さを外れている: \(remaining)")
    }

    @Test func 残り時間は待つ段では無い() {
        #expect(Timeline().remainingInPhase == nil)
    }

    // MARK: - 届かなかった時間を数えない

    @Test func 止まっていた時間は数えない() {
        // 背面から戻ってきて、1 回に 30 秒ぶんの差が乗って届いた場合。
        var timeline = Self.started()
        timeline.advance(by: 30)
        #expect(timeline.phase == .daily, "止まっていた時間で段が飛んでいる")
        #expect(timeline.elapsedInPhase <= Timeline.maximumStep,
                "1 回で上限より多く数えている: \(timeline.elapsedInPhase)")
    }

    @Test func 届く間隔が変わっても進む総量は変わらない() {
        // iPad Pro は 120Hz、ほかは 60Hz。間引かれて 30Hz まで落ちることもある。
        // どの間隔でも、同じ秒数ぶん届けば同じ段に着くこと。
        let phases = [1.0 / 120, 1.0 / 60, 1.0 / 30].map {
            Self.advanced(Self.started(), bySeconds: 16, step: $0).phase
        }
        #expect(Set(phases).count == 1, "間隔で着く段が変わる: \(phases)")
        #expect(phases.first == .warning)
    }

    @Test func 壊れた値や逆行では進まない() {
        var timeline = Self.started()
        timeline.advance(by: .nan)
        timeline.advance(by: .infinity)
        timeline.advance(by: -5)
        timeline.advance(by: 0)
        #expect(timeline.elapsedInPhase == 0, "進んではいけない値で進んでいる")
        #expect(timeline.phase == .daily)
    }

    // MARK: - 早期終了とやり直し

    @Test func 揺れの後に出ると結果へ飛ぶ() {
        var timeline = Self.advanced(Self.started(), bySeconds: 50)
        #expect(timeline.phase == .aftermath)
        timeline.evacuate()
        #expect(timeline.phase == .result)
    }

    @Test func 揺れの最中でも出られる() {
        // 出られないことにすると、「揺れの最中に外へ出ない」という戒めを
        // 体験する道がどこにも無くなる。正しくなかったことは採点のほうで伝える。
        var timeline = Self.advanced(Self.started(), bySeconds: 26)
        #expect(timeline.phase == .shaking)
        timeline.evacuate()
        #expect(timeline.phase == .result)
    }

    @Test func 揺れが始まる前には出られない() {
        for seconds in [1.0, 16.0] {
            var timeline = Self.advanced(Self.started(), bySeconds: seconds)
            let before = timeline.phase
            timeline.evacuate()
            #expect(timeline.phase == before, "\(before) で外へ出られてしまう")
        }
    }

    @Test func 結果に入ると経過を持ち越さない() {
        // 揺れの後を越えて結果に入ったとき、あまりが結果の経過に残らないこと。
        let timeline = Self.advanced(Self.started(), bySeconds: 124)
        #expect(timeline.phase == .result)
        #expect(timeline.elapsedInPhase == 0, "待つ段に経過が残っている: \(timeline.elapsedInPhase)")
    }

    @Test func やり直すと告知に戻る() {
        var timeline = Self.advanced(Self.started(), bySeconds: 50)
        timeline.restart()
        #expect(timeline.phase == .notice)
        #expect(timeline.elapsedInPhase == 0)
    }

    @Test func やり直した後も最初から進む() {
        var timeline = Self.advanced(Self.started(), bySeconds: 50)
        timeline.restart()
        timeline.start()
        #expect(timeline.phase == .daily)
        #expect(Self.advanced(timeline, bySeconds: 14).phase == .daily, "やり直し後に進み方が変わっている")
    }

    @Test func 行動不能になれるのは揺れの最中だけ() {
        for phase in GamePhase.allCases {
            var timeline = Timeline()
            timeline.restart()
            if phase != .notice {
                timeline.start()
                while timeline.phase != phase, timeline.phase != .result {
                    timeline.advance(by: Timeline.maximumStep)
                }
            }
            guard timeline.phase == phase else { continue }

            timeline.incapacitate()

            let expected: GamePhase = phase == .shaking ? .result : phase
            #expect(timeline.phase == expected,
                    "\(phase) で行動不能の扱いが違う")
        }
    }

    @Test func 行動不能で結果に入ると経過を持ち越さない() {
        var timeline = Timeline()
        timeline.start()
        while timeline.phase != .shaking {
            timeline.advance(by: Timeline.maximumStep)
        }
        timeline.advance(by: Timeline.maximumStep)

        timeline.incapacitate()

        #expect(timeline.phase == .result)
        #expect(timeline.elapsedInPhase == 0, "前の段の経過が結果まで付いてきている")
    }
}
