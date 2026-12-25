import Foundation

/// 体験の段。順に進み、戻らない。
///
/// 長さを持つ段（`duration` が非 nil）は時間で次へ進む。`notice` と `result` は
/// 人の操作を待つ段なので長さを持たず、時間では動かない。
nonisolated enum GamePhase: CaseIterable, Sendable {
    /// 揺れと警報音の告知。Start を待つ。
    case notice
    /// 日常。部屋とコンロ・玄関の位置を覚える。
    case daily
    /// 警報。安全な場所へ移る猶予。
    case warning
    /// 揺れ。姿勢を保つ。
    case shaking
    /// 揺れの後。火の始末から避難まで。
    case aftermath
    /// 結果。
    case result

    /// この段の長さ。合計 123 秒で、告知を含めても 3 分に収まる。
    /// 操作を待つ段は nil。
    var duration: TimeInterval? {
        switch self {
        case .notice: nil
        case .daily: 15
        case .warning: 8
        case .shaking: 25
        case .aftermath: 75
        case .result: nil
        }
    }

    /// 進んだ先。最後の段では nil。
    var next: GamePhase? {
        let all = Self.allCases
        guard let index = all.firstIndex(of: self), index + 1 < all.count else { return nil }
        return all[index + 1]
    }
}
