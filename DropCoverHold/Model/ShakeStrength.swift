import Foundation

/// 揺れの強さの段。告知画面で選ぶ。
///
/// 段の名前と実際の振れ幅の対応は、ここだけで決める。等間隔には割らない。
/// 振れ幅を等分すると、いちばん弱い段でも全開の 3 分の 1 残ってしまい、
/// 「弱め」を選んだ人には強すぎる。
nonisolated enum ShakeStrength: CaseIterable, Sendable {
    /// 揺らさない。画面の動きを抑える設定が入っているときの既定。
    case none
    /// かすかに。揺れていることは分かる程度。家具は倒さない。
    case gentle
    /// 全開。家具が倒れる。
    case full

    /// `QuakeCurve` の振れ幅に掛かる倍率（0〜1）。
    ///
    /// 掛かるのはカメラの動きだけ。粉塵も本棚の転倒も警報も、どの段でも起きる。
    var intensity: Float {
        switch self {
        case .none: 0
        case .gentle: 0.1
        case .full: 1
        }
    }

    /// 家具が倒れるか。
    ///
    /// 倒れるのは全開のときだけ。弱めたい人には、物が倒れてくること自体が強すぎる。
    ///
    /// 倒れない段を選んだ人は、本棚の危険をこの作品では学べない。
    /// 採点を入れる段で、設定によって取れる点が変わってよいかを決める（NOTES.md に保留）。
    var topplesFurniture: Bool {
        switch self {
        case .none, .gentle: false
        case .full: true
        }
    }
}
