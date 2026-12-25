import Testing
import simd
@testable import DropCoverHold

@Suite struct QuakeHazardTests {
    private let layout = RoomLayout.standard

    private func shelf() throws -> RoomLayout.Placed {
        try #require(layout.placedFurnishings.first { $0.furnishing == .bookshelf })
    }

    @Test func 本棚は壁を背にして部屋の中へ倒れる() throws {
        let shelf = try shelf()
        let direction = QuakeHazard.fallDirection(of: shelf)

        #expect(length(direction) == 1, "向きが単位の長さになっていない")
        // 左の壁際にあるので、部屋の中心は +x 側。
        #expect(direction == SIMD3(1, 0, 0))
    }

    @Test func 倒れる先は部屋の中を向く() {
        // 置き場所を変えても、壁ではなく部屋の中へ倒れること。
        let cases: [(center: SIMD3<Float>, size: SIMD3<Float>, expected: SIMD3<Float>)] = [
            (SIMD3(-2.3, 0.9, 0), SIMD3(0.4, 1.8, 0.9), SIMD3(1, 0, 0)),
            (SIMD3(2.3, 0.9, 0), SIMD3(0.4, 1.8, 0.9), SIMD3(-1, 0, 0)),
            (SIMD3(0, 0.9, -1.8), SIMD3(0.9, 1.8, 0.4), SIMD3(0, 0, 1)),
            (SIMD3(0, 0.9, 1.8), SIMD3(0.9, 1.8, 0.4), SIMD3(0, 0, -1)),
        ]
        for one in cases {
            let placed = RoomLayout.Placed(
                furnishing: .bookshelf,
                box: RoomLayout.Box(center: one.center, size: one.size),
                standPoint: .zero)
            #expect(QuakeHazard.fallDirection(of: placed) == one.expected)
        }
    }

    @Test func 倒れた本棚は背の高さぶん前へ届く() throws {
        let shelf = try shelf()
        let zone = QuakeHazard.fallZone(of: shelf)

        // 前面は x = -2.3 + 0.4/2 = -2.1。そこから高さ 1.8 ぶん +x へ。
        let front = shelf.box.center.x + shelf.box.size.x / 2
        #expect(abs(zone.center.x - (front + shelf.box.size.y / 2)) < 0.001)
        #expect(abs(zone.size.x - shelf.box.size.y) < 0.001, "届く長さが背の高さになっていない")
        #expect(abs(zone.size.z - shelf.box.size.z) < 0.001, "横幅が変わっている")
        #expect(abs(zone.center.z - shelf.box.center.z) < 0.001)
    }

    @Test func 本棚の立ち位置は下敷きになる() throws {
        let shelf = try shelf()
        #expect(QuakeHazard.fallZone(of: shelf).coversOnFloor(shelf.standPoint),
                "本棚の前に立っていても無事になっている。危ないことが伝わらない")
    }

    @Test func 本棚から離れていれば無事() throws {
        let shelf = try shelf()
        let zone = QuakeHazard.fallZone(of: shelf)

        #expect(!zone.coversOnFloor(layout.initialStandPoint), "始めの立ち位置が危険地帯に入っている")
        for placed in layout.placedFurnishings where placed.furnishing != .bookshelf {
            #expect(!zone.coversOnFloor(placed.standPoint),
                    "\(placed.furnishing) の前が本棚の下敷きになる。逃げ場が無くなる")
        }
    }

    @Test func 下敷きになっても一撃では終わらない() {
        // 一度の失敗でいきなり動けなくなると、何が起きたか分からないまま終わる。
        #expect(QuakeHazard.bookshelfDamage < GameSession.fullHealth)
        #expect(QuakeHazard.bookshelfDamage > 0)
    }

    @Test func 本棚が倒れるのは揺れが育ってから() throws {
        let duration = try #require(GamePhase.shaking.duration)
        let at = QuakeHazard.bookshelfTopplesAt

        #expect(at > QuakeCurve.riseDuration, "揺れていないうちに倒れる")
        #expect(at < duration - QuakeCurve.settleDuration, "収まりかけてから倒れる")
        #expect(QuakeCurve.envelope(at: at, duration: duration) > 0.99, "山の最中に倒れていない")
    }

    @Test func 床の面で見た入り判定は高さを見ない() {
        let box = RoomLayout.Box(center: SIMD3(0, 5, 0), size: SIMD3(2, 0.1, 2))
        #expect(box.coversOnFloor(SIMD3(0.5, 0, -0.5)))
        #expect(!box.coversOnFloor(SIMD3(1.5, 0, 0)))
        #expect(!box.coversOnFloor(SIMD3(0, 0, -1.5)))
    }
}
