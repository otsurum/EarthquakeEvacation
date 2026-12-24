import RealityKit

/// タップできる物に付ける印。何であるかと、扱うときに立つ床の位置を持つ。
///
/// 立ち位置を物そのものに持たせているので、タップされたエンティティから祖先をたどれば
/// 行き先が分かる。どの物かは `RoomLayout.Furnishing` が鍵で、連番は使わない。
nonisolated struct InteractableComponent: Component {
    var furnishing: RoomLayout.Furnishing
    var standPoint: SIMD3<Float>
}

extension Entity {
    /// 自分から祖先へ上がって、最初に見つかった印を返す。無ければ nil。
    ///
    /// 当たり判定を親の外形ひとつにまとめてあるので、普段は自分自身が印を持っている。
    /// 子に当たり判定が増えても行き先を見失わないよう、上へたどる形にしてある。
    func nearestInteractable() -> InteractableComponent? {
        var current: Entity? = self
        while let candidate = current {
            if let interactable = candidate.components[InteractableComponent.self] {
                return interactable
            }
            current = candidate.parent
        }
        return nil
    }
}
