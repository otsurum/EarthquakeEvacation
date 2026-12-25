import Foundation
import RealityKit
import Testing
import simd
@testable import DropCoverHold

/// 揺れを部屋に当てる側。倒れる・倒れないの判断と、被害を返す回数を押さえる。
///
/// 描画は要らない。エンティティはそのまま組めるので、転倒の判断はここで通せる。
@MainActor @Suite struct QuakeDirectorTests {
    private let layout = RoomLayout.standard
    private let duration = 25.0
    /// 本棚が倒れた後の時刻。境界ちょうどは踏まない。
    private var afterTopple: TimeInterval { QuakeHazard.bookshelfTopplesAt + 0.5 }

    private func make() -> QuakeDirector {
        QuakeDirector(room: RoomBuilder.build(layout), layout: layout)
    }

    private func standPoint(of furnishing: RoomLayout.Furnishing) throws -> SIMD3<Float> {
        try #require(layout.placedFurnishings.first { $0.furnishing == furnishing }).standPoint
    }

    @Test func 本棚の前に立っていると下敷きになる() throws {
        let director = make()
        let damage = director.update(
            elapsed: afterTopple, duration: duration,
            topplesFurniture: true, playerStandPoint: try standPoint(of: .bookshelf))

        #expect(damage == QuakeHazard.bookshelfDamage)
    }

    @Test func 倒さない設定なら下敷きにならない() throws {
        let director = make()
        let damage = director.update(
            elapsed: afterTopple, duration: duration,
            topplesFurniture: false, playerStandPoint: try standPoint(of: .bookshelf))

        #expect(damage == nil, "倒さない設定なのに被害が出ている")
    }

    @Test func 倒さない設定のまま最後まで何も起きない() throws {
        let director = make()
        let at = try standPoint(of: .bookshelf)
        for elapsed in stride(from: 0.0, through: duration, by: 0.25) {
            #expect(director.update(
                elapsed: elapsed, duration: duration,
                topplesFurniture: false, playerStandPoint: at) == nil)
        }
    }

    @Test func 離れていれば倒れても無事() throws {
        let director = make()
        let damage = director.update(
            elapsed: afterTopple, duration: duration,
            topplesFurniture: true, playerStandPoint: try standPoint(of: .table))

        #expect(damage == nil)
    }

    @Test func 倒れる前は何も起きない() throws {
        let director = make()
        let at = try standPoint(of: .bookshelf)
        // 倒れる時刻の手前まで。境界ちょうどは踏まない。
        for elapsed in stride(from: 0.25, to: QuakeHazard.bookshelfTopplesAt - 0.25, by: 0.25) {
            #expect(director.update(
                elapsed: elapsed, duration: duration,
                topplesFurniture: true, playerStandPoint: at) == nil)
        }
    }

    @Test func 同じ転倒で二度は取られない() throws {
        let director = make()
        let at = try standPoint(of: .bookshelf)

        let first = director.update(
            elapsed: afterTopple, duration: duration, topplesFurniture: true, playerStandPoint: at)
        #expect(first == QuakeHazard.bookshelfDamage)

        for elapsed in stride(from: afterTopple + 0.25, through: duration, by: 0.25) {
            #expect(director.update(
                elapsed: elapsed, duration: duration,
                topplesFurniture: true, playerStandPoint: at) == nil,
                "倒れた本棚で何度も体力を取られる")
        }
    }

    @Test func やり直すともう一度倒れる() throws {
        let director = make()
        let at = try standPoint(of: .bookshelf)
        _ = director.update(
            elapsed: afterTopple, duration: duration, topplesFurniture: true, playerStandPoint: at)

        director.reset()

        #expect(director.update(
            elapsed: afterTopple, duration: duration,
            topplesFurniture: true, playerStandPoint: at) == QuakeHazard.bookshelfDamage,
            "やり直したのに本棚が倒れたままになっている")
    }

    @Test func やり直すと本棚が立ち位置へ戻る() throws {
        let room = RoomBuilder.build(layout)
        let director = QuakeDirector(room: room, layout: layout)
        let shelf = try #require(room.findEntity(named: RoomLayout.Furnishing.bookshelf.rawValue))
        let standing = shelf.transform

        _ = director.update(
            elapsed: afterTopple, duration: duration,
            topplesFurniture: true, playerStandPoint: try standPoint(of: .bookshelf))
        // 転倒は補間で動くので、途中の姿勢は見ずに戻りだけを見る。
        shelf.stopAllAnimations()
        shelf.position = SIMD3(0, 0, 0)

        director.reset()

        #expect(shelf.position == standing.translation, "立て直されていない")
    }
}
