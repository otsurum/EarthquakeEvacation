import Testing
@testable import DropCoverHold

@Suite struct ActionLogTests {
    @Test func 起きた段ごとに覚える() {
        var log = ActionLog()
        log.record(.turnOffStove, in: .shaking)

        #expect(log.contains(.turnOffStove, in: .shaking))
        #expect(!log.contains(.turnOffStove, in: .aftermath))
        #expect(!log.contains(.closeGasValve, in: .shaking))
    }

    @Test func 同じ行動を二度しても両方残る() {
        var log = ActionLog()
        log.record(.putOnShoes, in: .daily)
        log.record(.putOnShoes, in: .aftermath)

        #expect(log.contains(.putOnShoes, in: .daily))
        #expect(log.contains(.putOnShoes, in: .aftermath))
        #expect(log.entries.count == 2)
    }

    @Test func どちらが先かを答える() {
        var log = ActionLog()
        log.record(.closeGasValve, in: .aftermath)
        log.record(.turnOffBreaker, in: .aftermath)

        #expect(log.happened(.closeGasValve, before: .turnOffBreaker))
        #expect(!log.happened(.turnOffBreaker, before: .closeGasValve))
    }

    @Test func 相手が一度も起きていなければ先とみなす() {
        // 元栓を閉めないままブレーカーを触った場合がこれ。
        var log = ActionLog()
        log.record(.turnOffBreaker, in: .aftermath)

        #expect(log.happened(.turnOffBreaker, before: .closeGasValve))
    }

    @Test func 自分が起きていなければ先ではない() {
        var log = ActionLog()
        log.record(.closeGasValve, in: .aftermath)

        #expect(!log.happened(.turnOffBreaker, before: .closeGasValve))
    }

    @Test func 何も起きていなければどちらも先ではない() {
        let log = ActionLog()
        for action in PlayerAction.allCases {
            for other in PlayerAction.allCases {
                #expect(!log.happened(action, before: other))
            }
        }
    }
}
