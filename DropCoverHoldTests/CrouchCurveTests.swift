import Foundation
import Testing
@testable import DropCoverHold

/// 身を守る姿勢をとる動きの進み具合。
@Suite struct CrouchCurveTests {
    @Test func 立った状態から始まり進むと潜り込む() {
        var progress: Float = 0
        for _ in 0..<60 {
            progress = CrouchCurve.advance(progress, toward: true, step: 1.0 / 60)
        }
        #expect(progress == 1, "1 秒かけても潜り込み切っていない")
    }

    @Test func 手を離すと同じ速さで戻る() {
        let down = CrouchCurve.advance(0, toward: true, step: CrouchCurve.duration / 4)
        let up = CrouchCurve.advance(down, toward: false, step: CrouchCurve.duration / 4)
        #expect(up == 0, "下りたぶんが戻っていない")
    }

    @Test func 進み具合は0から1に収まる() {
        #expect(CrouchCurve.advance(1, toward: true, step: 10) == 1)
        #expect(CrouchCurve.advance(0, toward: false, step: 10) == 0)
    }

    @Test func 大きな刻みが来ても上限までしか進まない() {
        // 経過時刻の差をそのまま足さない。裏に回って戻ってきた回で飛ばない。
        let once = CrouchCurve.advance(0, toward: true, step: 3600)
        let expected = Float(Timeline.maximumStep / CrouchCurve.duration)
        #expect(abs(once - expected) < 0.0001, "1 コマで \(once) まで進んでいる")
        #expect(once < 1, "1 コマで潜り込み切っている")
    }

    @Test func 壊れた刻みでは動かない() {
        for step in [Double.nan, .infinity, -1, 0] {
            #expect(CrouchCurve.advance(0.5, toward: true, step: step) == 0.5,
                    "step=\(step) で動いてしまう")
        }
    }

    @Test func 壊れた進み具合は立った扱いになる() {
        #expect(CrouchCurve.eased(at: .nan) == 0)
        #expect(CrouchCurve.advance(.nan, toward: false, step: 0) == 0)
    }

    @Test func 端では速さが0になる() {
        #expect(CrouchCurve.eased(at: 0) == 0)
        #expect(CrouchCurve.eased(at: 1) == 1)
        #expect(CrouchCurve.eased(at: 0.5) == 0.5, "真ん中が偏っている")

        // まっすぐ上がるのではなく、前半は遅れて後半で追いつく。
        // 差を引き算で較べると浮動小数の端数で向きが変わるので、
        // まっすぐな線そのもの（= 進み具合）と較べる。
        #expect(CrouchCurve.eased(at: 0.25) < 0.25, "動き出しの角が取れていない")
        #expect(CrouchCurve.eased(at: 0.75) > 0.75, "止まりの角が取れていない")
    }

    @Test func 進むほど深くなる() {
        var last = CrouchCurve.eased(at: 0)
        for tenth in 1...10 {
            let now = CrouchCurve.eased(at: Float(tenth) / 10)
            #expect(now > last, "\(tenth)/10 で戻っている")
            last = now
        }
    }
}

/// 潜り込む先。
@Suite struct ShelterOffsetTests {
    private let layout = RoomLayout.standard

    @Test func 机の前なら机の下へ寄る() throws {
        let offset = layout.shelterOffset(standingAt: .table)
        #expect(offset != .zero, "机の前なのに寄らない")
        #expect(offset.y == 0, "潜り込みで高さが動いている")

        // 寄った先が本当に机の天板の下に入っていること。
        let table = try #require(layout.placedFurnishings.first { $0.furnishing == .table })
        let landed = table.standPoint + offset
        #expect(table.box.coversOnFloor(landed), "寄った先が机の下に入っていない")
    }

    @Test func 机以外の前では寄らない() {
        // どこからでも潜り込めると、離れた所から机の下へ瞬間移動できてしまう。
        for furnishing in RoomLayout.Furnishing.allCases where furnishing != .table {
            #expect(layout.shelterOffset(standingAt: furnishing) == .zero,
                    "\(furnishing) の前から机の下へ移動している")
        }
    }

    @Test func どこにも立っていなければ寄らない() {
        #expect(layout.shelterOffset(standingAt: nil) == .zero)
    }

    @Test func 机が無い部屋でも落ちない() {
        var layout = RoomLayout.standard
        layout.placedFurnishings.removeAll { $0.furnishing == .table }
        #expect(layout.shelterOffset(standingAt: .table) == .zero)
    }

    @Test func しゃがんだ目の高さは机の天板より下() throws {
        let table = try #require(layout.placedFurnishings.first { $0.furnishing == .table })
        let tableTop = table.box.center.y + table.box.size.y / 2
        #expect(layout.crouchedEyeHeight < tableTop, "頭が天板の下に入らない")
        #expect(layout.crouchedEyeHeight > 0, "床より下に沈んでいる")
        #expect(layout.crouchedEyeHeight < layout.eyeHeight, "しゃがんだほうが高い")
    }
}
