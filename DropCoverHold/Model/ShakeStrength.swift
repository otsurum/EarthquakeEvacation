import Foundation

/// 揺れの強さの段。告知画面で選ぶ。
///
/// 段の名前と実際の振れ幅の対応は、ここだけで決める。等間隔には割らない。
/// 振れ幅を等分すると、いちばん弱い段でも全開の 3 分の 1 残ってしまい、
/// 「弱め」を選んだ人には強すぎる。段ごとにおよそ 3 倍ずつにしてある。
nonisolated enum ShakeStrength: CaseIterable, Sendable {
    /// 揺らさない。画面の動きを抑える設定が入っているときの既定。
    case none
    /// かすかに。揺れていることは分かる程度。
    case gentle
    /// それなりに。
    case moderate
    /// 全開。
    case full

    /// `QuakeCurve` の振れ幅に掛かる倍率（0〜1）。
    ///
    /// 掛かるのはカメラの動きだけ。粉塵も本棚の転倒も警報も、どの段でも起きる。
    var intensity: Float {
        switch self {
        case .none: 0
        case .gentle: 0.1
        case .moderate: 0.32
        case .full: 1
        }
    }
}
