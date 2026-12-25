import Testing
import simd
@testable import DropCoverHold

@Suite struct QuakeCurveTests {
    /// 揺れの段の長さ。実際に使う値で確かめる。
    private let duration = 25.0

    private func magnitude(at elapsed: Double, intensity: Float = 1) -> Float {
        length(QuakeCurve.motion(at: elapsed, duration: duration, intensity: intensity).offset)
    }

    @Test func 強さが0なら揺れない() {
        for elapsed in stride(from: 0.5, through: 24.5, by: 0.5) {
            #expect(QuakeCurve.motion(at: elapsed, duration: duration, intensity: 0) == .still)
        }
    }

    @Test func 始まりと終わりでは揺れていない() {
        #expect(QuakeCurve.motion(at: 0, duration: duration, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: duration, duration: duration, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: duration + 1, duration: duration, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: -1, duration: duration, intensity: 1) == .still)
    }

    @Test func 立ち上がってから収まる() {
        let rising = QuakeCurve.envelope(at: 1, duration: duration)
        let peak = QuakeCurve.envelope(at: 8, duration: duration)
        let settling = QuakeCurve.envelope(at: 24, duration: duration)

        #expect(rising > 0, "立ち上がりの途中で止まっている")
        #expect(rising < peak, "立ち上がり切ってから山に入っていない")
        #expect(peak > 0.99, "山で全開になっていない")
        #expect(settling < peak, "収まっていない")
        #expect(settling > 0, "終わる前に揺れが消えている")
    }

    @Test func 山は揺れの段のなかほどにある() {
        // 立ち上がり 2.5 秒・収まり 8 秒なので、全開でいられるのは 2.5〜17 秒。
        #expect(QuakeCurve.envelope(at: QuakeCurve.riseDuration, duration: duration) > 0.99)
        #expect(QuakeCurve.envelope(at: duration - QuakeCurve.settleDuration, duration: duration) > 0.99)
        #expect(QuakeCurve.envelope(at: QuakeCurve.riseDuration / 2, duration: duration) < 0.99)
        #expect(QuakeCurve.envelope(at: duration - QuakeCurve.settleDuration / 2, duration: duration) < 0.99)
    }

    @Test func 強さに比例する() throws {
        let elapsed = 8.0
        let full = magnitude(at: elapsed)
        let half = magnitude(at: elapsed, intensity: 0.5)

        try #require(full > 0)
        #expect(abs(half * 2 - full) < full * 0.001, "強さが振れ幅にそのまま掛かっていない")
    }

    @Test func 強さは1を超えない() {
        let full = magnitude(at: 8, intensity: 1)
        #expect(magnitude(at: 8, intensity: 5) == full)
    }

    @Test func 振れ幅と傾きが決めた範囲に収まる() {
        for elapsed in stride(from: 0.0, through: duration, by: 0.05) {
            let motion = QuakeCurve.motion(at: elapsed, duration: duration, intensity: 1)
            #expect(motion.offset.x.magnitude <= QuakeCurve.maximumOffset)
            #expect(motion.offset.y.magnitude <= QuakeCurve.maximumOffset)
            #expect(motion.offset.z.magnitude <= QuakeCurve.maximumOffset)
            #expect(motion.roll.magnitude <= QuakeCurve.maximumRoll)
        }
    }

    @Test func 縦揺れは横揺れより小さい() {
        // 真下から突き上げる揺れにすると、何が起きているか見えにくくなる。
        var widestVertical: Float = 0
        var widestHorizontal: Float = 0
        for elapsed in stride(from: 0.0, through: duration, by: 0.05) {
            let offset = QuakeCurve.motion(at: elapsed, duration: duration, intensity: 1).offset
            widestVertical = max(widestVertical, offset.y.magnitude)
            widestHorizontal = max(widestHorizontal, offset.x.magnitude)
        }
        #expect(widestVertical < widestHorizontal)
    }

    @Test func 同じ時刻には同じ揺れが出る() {
        // 乱数を混ぜない。混ぜると、どの行動が良かったかを点数で較べられなくなる。
        for elapsed in [1.0, 6.0, 12.5, 20.0] {
            #expect(QuakeCurve.motion(at: elapsed, duration: duration, intensity: 1)
                == QuakeCurve.motion(at: elapsed, duration: duration, intensity: 1))
        }
    }

    @Test func 揺れは向きを変えながら続く() throws {
        // 同じ向きへ流れ続けるのではなく、往復していること。
        var sawPositive = false
        var sawNegative = false
        for elapsed in stride(from: 3.0, through: 15.0, by: 0.02) {
            let x = QuakeCurve.motion(at: elapsed, duration: duration, intensity: 1).offset.x
            if x > QuakeCurve.maximumOffset * 0.5 { sawPositive = true }
            if x < -QuakeCurve.maximumOffset * 0.5 { sawNegative = true }
        }
        #expect(sawPositive && sawNegative)
    }

    @Test func 壊れた値では揺れない() {
        #expect(QuakeCurve.motion(at: .nan, duration: duration, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: 8, duration: .nan, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: 8, duration: duration, intensity: .nan) == .still)
        #expect(QuakeCurve.motion(at: .infinity, duration: duration, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: 8, duration: 0, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: 8, duration: -5, intensity: 1) == .still)
        #expect(QuakeCurve.motion(at: 8, duration: duration, intensity: -1) == .still)
    }
}
