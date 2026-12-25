import Testing
@testable import DropCoverHold

/// どの物の前で、どの段に、何が出来るか。
///
/// 「点を取りこぼす罠」を作っていないことをここで押さえる。
@Suite struct PlayerActionTests {
    private func available(
        _ furnishing: RoomLayout.Furnishing?, _ phase: GamePhase
    ) -> [PlayerAction] {
        PlayerAction.available(at: furnishing, during: phase)
    }

    @Test func どこにも寄っていなければ何も出来ない() {
        for phase in GamePhase.allCases {
            #expect(available(nil, phase).isEmpty)
        }
    }

    @Test func 机と本棚の前では何も出来ない() {
        // 机の前は身を守る場所。姿勢を取る操作はパレットではなく別仕立て。
        for furnishing in [RoomLayout.Furnishing.table, .bookshelf] {
            for phase in GamePhase.allCases {
                #expect(available(furnishing, phase).isEmpty,
                        "\(furnishing) の \(phase) に行動が出ている")
            }
        }
    }

    @Test func 揺れの後の始末は揺れの後に出る() {
        #expect(available(.stove, .aftermath) == [.turnOffStove])
        #expect(available(.gasValve, .aftermath) == [.closeGasValve])
        #expect(available(.breaker, .aftermath) == [.turnOffBreaker])
        #expect(available(.frontDoor, .aftermath).contains(.openFrontDoor))
    }

    @Test func 加点が揺れの後だけの行動は揺れの前に出さない() {
        // 先に済ませてしまうと二度と取れなくなる。そういう罠を作らない。
        let onlyAfterwards: [(RoomLayout.Furnishing, PlayerAction)] = [
            (.gasValve, .closeGasValve),
            (.breaker, .turnOffBreaker),
            (.frontDoor, .openFrontDoor),
        ]
        for (furnishing, action) in onlyAfterwards {
            for phase in GamePhase.allCases where phase != .aftermath {
                #expect(!available(furnishing, phase).contains(action),
                        "\(phase) に \(action) が出ている。先に済ませると点を取れなくなる")
            }
        }
    }

    @Test func 咎められる行動は揺れの最中にも出る() {
        // 出さないと、その戒めを体験する道がどこにも無くなる。
        #expect(available(.stove, .shaking).contains(.turnOffStove))
        #expect(available(.frontDoor, .shaking).contains(.leave))
    }

    @Test func 靴はいつでも履ける() {
        // 最後の状態で採点するので、早く履いても損をしない。
        for phase in [GamePhase.daily, .warning, .shaking, .aftermath] {
            #expect(available(.frontDoor, phase).contains(.putOnShoes),
                    "\(phase) に靴を履けない")
        }
    }

    @Test func 揺れが始まる前に外へは出られない() {
        for phase in [GamePhase.notice, .daily, .warning] {
            #expect(!available(.frontDoor, phase).contains(.leave))
        }
    }

    @Test func どの行動にも出来る場所がある() {
        // 呼び出し元の無い行動を残さない。
        for action in PlayerAction.allCases {
            let reachable = RoomLayout.Furnishing.allCases.contains { furnishing in
                GamePhase.allCases.contains { available(furnishing, $0).contains(action) }
            }
            #expect(reachable, "\(action) はどこからも出来ない")
        }
    }
}
