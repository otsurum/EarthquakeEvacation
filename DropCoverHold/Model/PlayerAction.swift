import Foundation

/// 採点の対象になる行動。
///
/// どの段で起きたかで意味が変わるものがある（火の始末は揺れの後なら加点、最中なら減点）。
/// だから行動そのものには段を持たせず、`ActionLog` が組にして覚える。
nonisolated enum PlayerAction: Sendable, CaseIterable {
    /// コンロの火を消す。
    case turnOffStove
    /// ガスの元栓を閉める。
    case closeGasValve
    /// ブレーカーを切る。
    case turnOffBreaker
    /// 玄関を開ける。
    case openFrontDoor
    /// 靴を履く。
    case putOnShoes
    /// 外へ出る。揺れの後なら避難、最中なら飛び出し。
    case leave
}

extension PlayerAction {
    /// その物の前で、その段に出来ること。画面に出す順に並ぶ。
    ///
    /// 出す段を絞るのは、点を取りこぼす罠を作らないため。加点が揺れの後だけの行動を
    /// それより前に出すと、済ませてしまった人は二度と取れなくなる。
    /// 逆に、減点のある行動（火の始末・外へ出る）は揺れの最中にも出す。
    /// 出さないと、その戒めを体験する道がどこにも無くなる。
    nonisolated static func available(
        at furnishing: RoomLayout.Furnishing?, during phase: GamePhase
    ) -> [PlayerAction] {
        guard let furnishing else { return [] }

        switch furnishing {
        case .stove:
            // 揺れの最中にも出す。行くこと自体が戒めの対象。
            return [.shaking, .aftermath].contains(phase) ? [.turnOffStove] : []
        case .gasValve:
            // においに気づくのは揺れが収まってから。それより前は触る理由が無い。
            return phase == .aftermath ? [.closeGasValve] : []
        case .breaker:
            return phase == .aftermath ? [.turnOffBreaker] : []
        case .frontDoor:
            // 靴はいつでも履ける。最後の状態で採点するので、早く履いても損をしない。
            // ただし体験が動いているあいだだけ。操作を待つ段では何も起こさせない。
            var actions: [PlayerAction] = [.daily, .warning, .shaking, .aftermath].contains(phase)
                ? [.putOnShoes] : []
            if phase == .aftermath { actions.append(.openFrontDoor) }
            if [.shaking, .aftermath].contains(phase) { actions.append(.leave) }
            return actions
        case .table, .bookshelf:
            return []
        }
    }
}
