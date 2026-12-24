import simd

/// 一人称の視線。ドラッグで少しずつ回り、上下だけ行き止まりを持つ。
///
/// 揺れをここに混ぜない。揺れはカメラ階層の別の段（`shakeOffset`）が受け持つので、
/// この型は「プレイヤーがどちらを向いているか」だけを表す。
nonisolated struct LookAngles: Sendable, Equatable {
    /// 真上・真下を向いて像がひっくり返らないよう、上下はここで止める。
    static let pitchLimit: Float = 80 * .pi / 180

    /// 水平の向き（ラジアン）。(-π, π] に収める。
    private(set) var yaw: Float
    /// 上下の向き（ラジアン）。±`pitchLimit` に収める。
    private(set) var pitch: Float

    init(yaw: Float = 0, pitch: Float = 0) {
        self.yaw = Self.wrapped(yaw)
        self.pitch = Self.clamped(pitch)
    }

    /// 指定ぶんだけ回した視線を返す。上下は端で止まり、水平は一周して繋がる。
    func turned(yaw deltaYaw: Float, pitch deltaPitch: Float) -> LookAngles {
        LookAngles(yaw: yaw + deltaYaw, pitch: pitch + deltaPitch)
    }

    /// カメラに与える回転。水平に回してから上下に倒す順で合成する。
    var orientation: simd_quatf {
        simd_quatf(angle: yaw, axis: SIMD3(0, 1, 0)) * simd_quatf(angle: pitch, axis: SIMD3(1, 0, 0))
    }

    /// 値が端を越えないよう、上下を切り詰める。
    ///
    /// `min`/`max` は NaN をそのまま通すので、先に弾く。視線が NaN で固まると、
    /// その後どれだけドラッグしても向きが戻らない。
    private static func clamped(_ pitch: Float) -> Float {
        guard pitch.isFinite else { return 0 }
        return min(max(pitch, -pitchLimit), pitchLimit)
    }

    /// 水平を (-π, π] に畳む。何周しても同じ向きとして扱えるようにする。
    private static func wrapped(_ yaw: Float) -> Float {
        guard yaw.isFinite else { return 0 }
        let turn = 2 * Float.pi
        var wrapped = yaw.truncatingRemainder(dividingBy: turn)
        if wrapped <= -Float.pi { wrapped += turn }
        if wrapped > Float.pi { wrapped -= turn }
        return wrapped
    }
}
