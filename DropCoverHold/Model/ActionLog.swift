import Foundation

/// 起きた行動を順に覚えておく。
///
/// 時刻は持たない。採点に要るのは「どの段で起きたか」と「どちらが先か」だけで、
/// 秒まで覚えると、計時の都合が採点に混ざり込む。
nonisolated struct ActionLog: Sendable, Equatable {
    nonisolated struct Entry: Sendable, Equatable {
        var action: PlayerAction
        var phase: GamePhase
    }

    private(set) var entries: [Entry] = []

    /// 行動を 1 つ足す。同じ行動が二度起きたら二度とも残す。
    mutating func record(_ action: PlayerAction, in phase: GamePhase) {
        entries.append(Entry(action: action, phase: phase))
    }

    /// その段でその行動が起きたか。
    func contains(_ action: PlayerAction, in phase: GamePhase) -> Bool {
        entries.contains { $0.action == action && $0.phase == phase }
    }

    /// `action` のほうが `other` より先に起きたか。
    ///
    /// `other` が一度も起きていなければ、`action` が起きた時点で「先」と見なす。
    /// ガスの元栓を閉めないままブレーカーを触った場合がこれに当たる。
    func happened(_ action: PlayerAction, before other: PlayerAction) -> Bool {
        guard let first = entries.firstIndex(where: { $0.action == action }) else { return false }
        guard let second = entries.firstIndex(where: { $0.action == other }) else { return true }
        return first < second
    }
}
