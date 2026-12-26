import Foundation

/// 身を守る姿勢をとる動きの進み具合。純粋関数だけ。
///
/// 「どこまで進んだか」と「どう見えるか」を分けてある。`advance` が前者、`eased` が後者。
/// 分けておかないと、途中で手を離したときに戻る動きが作れない。
nonisolated enum CrouchCurve {
    /// 立っている状態から潜り込み切るまでの時間。
    ///
    /// 実際にしゃがむのにかかる時間より少し速い。身を守る動作が間に合わないほど
    /// 遅いと、姿勢の点が操作の反応の悪さで決まってしまう。
    static let duration: TimeInterval = 0.4

    /// 届いた 1 コマぶんだけ進める。0 が立っている、1 が潜り込み切っている。
    ///
    /// 経過時刻の差をそのまま足さない。どれだけ大きい値が来ても、
    /// `Timeline.maximumStep` のぶんまでしか進まない。
    static func advance(_ progress: Float, toward holding: Bool, step: TimeInterval) -> Float {
        guard step.isFinite, step > 0 else { return clamped(progress) }
        let counted = min(step, Timeline.maximumStep)
        let delta = Float(counted / duration)
        return clamped(holding ? progress + delta : progress - delta)
    }

    /// 進み具合を、端で速さが 0 になる曲線に通した割合。動き出しと止まりの角を取る。
    ///
    /// 目の高さにも、机の下へ寄る水平の動きにも、同じ割合を掛ける。
    /// 別々の曲線にすると、沈むのと潜るのがばらばらに見える。
    static func eased(at progress: Float) -> Float {
        let t = clamped(progress)
        return t * t * (3 - 2 * t)
    }

    private static func clamped(_ value: Float) -> Float {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }
}
