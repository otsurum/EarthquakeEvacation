import Foundation
import simd

/// ある瞬間の揺れ。カメラの振れと傾き。
nonisolated struct QuakeMotion: Sendable, Equatable {
    static let still = QuakeMotion(offset: .zero, roll: 0)

    /// 振れ（メートル）。
    var offset: SIMD3<Float>
    /// 傾き（ラジアン）。
    var roll: Float
}

/// 揺れの形。経過時間から振れを出す純粋関数。
///
/// 乱数を使わない。同じ時刻には必ず同じ揺れが出る。毎回ちがう揺れ方をすると、
/// 「どの行動が良かったか」を点数で較べられなくなる。
nonisolated enum QuakeCurve {
    /// 全開のときの振れ幅（メートル）。
    static let maximumOffset: Float = 0.085
    /// 全開のときの傾き（ラジアン）。約 2 度。
    static let maximumRoll: Float = 0.035
    /// 立ち上がりにかける時間。
    static let riseDuration: TimeInterval = 2.5
    /// 収まるのにかける時間。
    static let settleDuration: TimeInterval = 8

    /// 揺れの強さの移り変わり（0〜1）。立ち上がり・山・収まりの 3 段。
    ///
    /// 粉塵の量もこれに合わせる。揺れていないのに埃が舞うと嘘になる。
    static func envelope(at elapsed: TimeInterval, duration: TimeInterval) -> Float {
        guard elapsed.isFinite, duration.isFinite,
              duration > 0, elapsed > 0, elapsed < duration else { return 0 }

        let rise = Float(min(1, elapsed / riseDuration))
        let settle = Float(min(1, (duration - elapsed) / settleDuration))
        let shaped = min(rise, settle)
        // 角を取る。切り替わりで動きが跳ねないようにする。
        return shaped * shaped * (3 - 2 * shaped)
    }

    /// その瞬間の揺れ。`intensity` は 0〜1 で、0 なら揺らさない。
    static func motion(at elapsed: TimeInterval, duration: TimeInterval, intensity: Float) -> QuakeMotion {
        guard intensity.isFinite, intensity > 0 else { return .still }

        let strength = envelope(at: elapsed, duration: duration) * min(intensity, 1)
        guard strength > 0 else { return .still }

        // 互いに割り切れない周期を重ねる。繰り返しに聞こえない範囲（およそ 1.3〜4.3 Hz）。
        let t = Float(elapsed)
        let sway = SIMD3(
            sin(t * 10.7) * 0.62 + sin(t * 19.3 + 1.7) * 0.38,
            sin(t * 27.1 + 0.9) * 0.34,
            sin(t * 14.5 + 2.3) * 0.58 + sin(t * 23.9) * 0.42)

        return QuakeMotion(
            offset: sway * (maximumOffset * strength),
            roll: sin(t * 8.3 + 0.4) * maximumRoll * strength)
    }
}
