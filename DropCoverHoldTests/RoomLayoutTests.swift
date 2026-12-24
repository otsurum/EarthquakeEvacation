import Testing
import simd
@testable import DropCoverHold

/// 部屋の配置。壁の外に立たせない・物にめり込ませないことを、描画なしで確かめる。
@Suite struct RoomLayoutTests {
    private let layout = RoomLayout.standard

    /// 立ち位置は壁からこれだけ離れていること。肩幅ぶんの余白。
    private static let wallMargin: Float = 0.3

    /// 床の面で見て、点が箱の真上にあるか。
    private func isOverFootprint(_ point: SIMD3<Float>, _ box: RoomLayout.Box) -> Bool {
        let withinX = (point.x - box.center.x).magnitude < box.size.x / 2
        let withinZ = (point.z - box.center.z).magnitude < box.size.z / 2
        return withinX && withinZ
    }

    /// 点が部屋の内側にあるか。
    private func isInsideRoom(_ point: SIMD3<Float>, margin: Float) -> Bool {
        point.x.magnitude <= layout.width / 2 - margin
            && point.z.magnitude <= layout.depth / 2 - margin
    }

    @Test func 置くと決めた物が過不足なく揃っている() {
        // 同じ物を二度置いたり、1 つ置き忘れたりしていないこと。
        let placed = layout.placedFurnishings.map(\.furnishing)
        #expect(Set(placed).count == placed.count, "同じ物が二度置かれている: \(placed)")
        #expect(Set(placed) == Set(RoomLayout.Furnishing.allCases), "置き忘れがある: \(placed)")
    }

    @Test func 物は部屋の内側に収まっている() {
        for placed in layout.placedFurnishings {
            let box = placed.box
            #expect(box.center.x.magnitude + box.size.x / 2 <= layout.width / 2 + 0.001,
                    "\(placed.furnishing) が左右の壁を越えている")
            #expect(box.center.z.magnitude + box.size.z / 2 <= layout.depth / 2 + 0.001,
                    "\(placed.furnishing) が前後の壁を越えている")
            #expect(box.center.y - box.size.y / 2 >= -0.001, "\(placed.furnishing) が床に埋まっている")
            #expect(box.center.y + box.size.y / 2 <= layout.height + 0.001,
                    "\(placed.furnishing) が天井を突き抜けている")
        }
    }

    @Test func 立ち位置は壁から離れている() {
        for placed in layout.placedFurnishings {
            #expect(isInsideRoom(placed.standPoint, margin: Self.wallMargin),
                    "\(placed.furnishing) の立ち位置が壁に近すぎる: \(placed.standPoint)")
        }
        #expect(isInsideRoom(layout.initialStandPoint, margin: Self.wallMargin),
                "開始位置が壁に近すぎる: \(layout.initialStandPoint)")
    }

    @Test func 立ち位置はどの物にもめり込まない() {
        let standPoints = layout.placedFurnishings.map(\.standPoint) + [layout.initialStandPoint]
        for standPoint in standPoints {
            for placed in layout.placedFurnishings {
                #expect(!isOverFootprint(standPoint, placed.box),
                        "\(standPoint) が \(placed.furnishing) の中にある")
            }
        }
    }

    @Test func 立ち位置は床の高さで持つ() {
        // 目の高さは CameraRig が足すので、配置側は床（y = 0）で持つ。
        for placed in layout.placedFurnishings {
            #expect(placed.standPoint.y == 0, "\(placed.furnishing) の立ち位置に高さが入っている")
        }
        #expect(layout.initialStandPoint.y == 0)
    }

    @Test func 立ち位置はそれぞれ別の場所() {
        let standPoints = layout.placedFurnishings.map(\.standPoint)
        for (index, standPoint) in standPoints.enumerated() {
            for other in standPoints[(index + 1)...] {
                #expect(simd_distance(standPoint, other) > 0.5, "立ち位置が重なっている: \(standPoint)")
            }
        }
    }

    @Test func 目の高さは立って見る高さ() {
        #expect(layout.eyeHeight > 1.2 && layout.eyeHeight < layout.height)
    }
}
