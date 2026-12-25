import Foundation

/// 採点の結果。項目ごとの内訳と、減点と、ランク。
///
/// 合計だけを返さないのは、何を取りこぼしたかを結果画面で 1 行ずつ出すため。
/// 点数は学習の動機づけで、内訳のほうが本体。
nonisolated struct ScoreBreakdown: Sendable, Equatable {
    /// 加点の項目。合わせて 100 点。
    nonisolated enum Item: CaseIterable, Sendable {
        /// 揺れる前に安全な場所へ移る。
        case safeSpot
        /// 揺れの間、身を守る姿勢でいる。
        case posture
        /// 火を始末する。
        case fire
        /// ガスの元栓を閉める。
        case gas
        /// ブレーカーを切る。
        case breaker
        /// 出口を確保する。
        case exit
        /// 靴を履く。
        case shoes

        /// この項目の満点。
        ///
        /// 身の安全の確保（場所と姿勢）に半分より多くを充てている。他のどの行動よりも先だから。
        ///
        /// 姿勢が 35 なのは、元あった「残り時間 5 点」を移したため。あの行だけは
        /// 「早く出よ」と読めて、公的な案内（「あわてて、外に飛び出さない」）と向きが
        /// 食い違っていた。出典を挙げられない行は置かない。NOTES.md に保留として残してある。
        var possible: Int {
            switch self {
            case .safeSpot: 20
            case .posture: 35
            case .fire: 10
            case .gas: 10
            case .breaker: 10
            case .exit: 10
            case .shoes: 5
            }
        }
    }

    /// 減点。やってはいけない行動。
    nonisolated enum Penalty: CaseIterable, Sendable {
        /// 揺れの最中に火を消しに行った。
        case fireDuringShaking
        /// 揺れの最中に外へ飛び出した。
        case outsideDuringShaking
        /// ガスのにおいがするのに電気のスイッチを触った。
        case switchWhileGasLeaking

        /// 引かれる点。
        var cost: Int {
            switch self {
            case .fireDuringShaking: 15
            case .outsideDuringShaking: 20
            case .switchWhileGasLeaking: 20
            }
        }
    }

    nonisolated enum Rank: Sendable {
        case s, a, b, c
    }

    /// 項目ごとの点。`Item.allCases` と同じ順に並ぶ。
    nonisolated struct Line: Sendable, Equatable {
        var item: Item
        var earned: Int
        var possible: Int

        /// 満点を取れたか。
        var isFull: Bool { earned == possible }
    }

    var lines: [Line]
    var penalties: [Penalty]
    /// 合計。0 未満にも 100 超にもしない。
    var total: Int
    var rank: Rank
    /// 残った体力。ランクの判定に使う。
    var health: Int
}
