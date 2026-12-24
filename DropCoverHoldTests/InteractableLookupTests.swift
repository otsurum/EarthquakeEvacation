import RealityKit
import Testing
@testable import DropCoverHold

/// タップされたエンティティから行き先を引く経路。印に当たる場合と、当たらずに終わる場合の両方を通す。
@MainActor @Suite struct InteractableLookupTests {
    private static let standPoint = SIMD3<Float>(1, 0, 2)

    private func marked() -> Entity {
        let entity = Entity()
        entity.components.set(InteractableComponent(furnishing: .table, standPoint: Self.standPoint))
        return entity
    }

    @Test func 自分が印を持っていればそれを返す() {
        let found = marked().nearestInteractable()
        #expect(found?.furnishing == .table)
        #expect(found?.standPoint == Self.standPoint)
    }

    @Test func 子から親の印まで上がる() {
        let parent = marked()
        let leg = Entity()
        let cap = Entity()
        leg.addChild(cap)
        parent.addChild(leg)
        // 2 段下から引いても、親の印に行き着くこと。
        #expect(cap.nearestInteractable()?.furnishing == .table)
    }

    @Test func 印がどこにも無ければ返さない() {
        let wall = Entity()
        let panel = Entity()
        wall.addChild(panel)
        #expect(panel.nearestInteractable() == nil)
    }

    @Test func 近い方の印を返す() {
        let outer = marked()
        let inner = Entity()
        inner.components.set(InteractableComponent(furnishing: .stove, standPoint: .zero))
        outer.addChild(inner)
        // 入れ子になっていても、たどり始めに近い方で止まること。
        #expect(inner.nearestInteractable()?.furnishing == .stove)
    }
}
