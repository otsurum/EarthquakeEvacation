import Testing
import simd
@testable import DropCoverHold

/// 視線の符号と行き止まり。向きの符号は読みでは確かめられないので、
/// 回した後の前方ベクトルそのもので押さえる。
@Suite struct LookAnglesTests {
    /// RealityKit のカメラは自分の -z を向いている。
    private static let forward = SIMD3<Float>(0, 0, -1)

    private static func heading(of angles: LookAngles) -> SIMD3<Float> {
        angles.orientation.act(forward)
    }

    @Test func 初期値は正面を向く() {
        let heading = Self.heading(of: LookAngles())
        #expect(heading.x.magnitude < 0.001)
        #expect(heading.y.magnitude < 0.001)
        #expect(heading.z < -0.999)
    }

    @Test func 右へ引くと右を向く() {
        // 画面を右へ引いたとき、RoomView は yaw を負の向きに回す。
        let heading = Self.heading(of: LookAngles().turned(yaw: -.pi / 2, pitch: 0))
        #expect(heading.x > 0.999, "右（+x）を向くはずが \(heading)")
    }

    @Test func 下へ引くと下を向く() {
        // 画面を下へ引いたとき、RoomView は pitch を負の向きに回す。
        let heading = Self.heading(of: LookAngles().turned(yaw: 0, pitch: -.pi / 4))
        #expect(heading.y < -0.7, "下（-y）を向くはずが \(heading)")
    }

    @Test func 上下は端で止まる() {
        // 端より十分に大きい角度を渡す（境界ぴったりは踏まない）。
        let up = LookAngles().turned(yaw: 0, pitch: .pi)
        let down = LookAngles().turned(yaw: 0, pitch: -.pi)
        #expect(up.pitch == LookAngles.pitchLimit)
        #expect(down.pitch == -LookAngles.pitchLimit)
    }

    @Test func 端で止まった後も戻れる() {
        let stuck = LookAngles().turned(yaw: 0, pitch: .pi)
        let recovered = stuck.turned(yaw: 0, pitch: -0.5)
        #expect(recovered.pitch < stuck.pitch)
        #expect(recovered.pitch > -LookAngles.pitchLimit)
    }

    @Test func 水平は一周して繋がる() {
        let turned = LookAngles().turned(yaw: 2 * .pi, pitch: 0)
        #expect(turned.yaw.magnitude < 0.001, "一周したら元の向きに戻るはずが \(turned.yaw)")
    }

    @Test func 水平は負の向きにも一周して繋がる() {
        // RoomView は右ドラッグで負の yaw を渡すので、負側が普段の経路になる。
        let turned = LookAngles().turned(yaw: -2 * .pi, pitch: 0)
        #expect(turned.yaw.magnitude < 0.001, "逆回りで一周しても戻るはずが \(turned.yaw)")
    }

    @Test func 水平は負の向きでも範囲に収まる() {
        for turns in 1...5 {
            let angles = LookAngles().turned(yaw: -Float(turns) * 2.5 * .pi, pitch: 0)
            #expect(angles.yaw > -Float.pi && angles.yaw <= .pi, "逆回り \(turns) 周で \(angles.yaw)")
        }
    }

    @Test func 水平は何周しても範囲に収まる() {
        for turns in 1...5 {
            let angles = LookAngles().turned(yaw: Float(turns) * 2.5 * .pi, pitch: 0)
            #expect(angles.yaw > -Float.pi && angles.yaw <= .pi, "\(turns) 周で \(angles.yaw)")
        }
    }

    @Test func 壊れた値で向きを失わない() {
        // ドラッグ量の計算が崩れても、視線が NaN のまま固まらないこと。
        // NaN が残ると、その後どれだけドラッグしても向きが戻らなくなる。
        #expect(LookAngles(yaw: .nan, pitch: 0).yaw == 0)
        #expect(LookAngles(yaw: 0, pitch: .nan).pitch == 0)
    }
}
