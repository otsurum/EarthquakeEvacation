import RealityKit
import Testing
@testable import DropCoverHold

/// カメラ台座。立ち位置と向きが、やり直しで持ち越されないことを押さえる。
@MainActor @Suite struct CameraRigTests {
    private let layout = RoomLayout.standard

    @Test func 開始位置は目の高さに置かれる() {
        let rig = CameraRig(layout: layout)
        #expect(rig.root.position.x == layout.initialStandPoint.x)
        #expect(rig.root.position.z == layout.initialStandPoint.z)
        #expect(rig.root.position.y == layout.eyeHeight, "立ち位置に目の高さが足されていない")
    }

    @Test func やり直すと開始位置と正面に戻る() {
        let rig = CameraRig(layout: layout)
        rig.look = LookAngles().turned(yaw: 1.2, pitch: -0.4)
        // 補間を待たずに済むよう、動いた後の状態を直に作る。
        rig.root.position = SIMD3(-2, 0.5, -1.5)

        rig.reset()

        #expect(rig.root.position.x == layout.initialStandPoint.x)
        #expect(rig.root.position.z == layout.initialStandPoint.z)
        #expect(rig.root.position.y == layout.eyeHeight, "立ち位置が前の回のまま残っている")
        #expect(rig.look == LookAngles(), "向きが前の回のまま残っている")
    }

    @Test func 姿勢をとると目が下がって机の下へ寄る() throws {
        let layout = RoomLayout.standard
        let rig = CameraRig(layout: layout)
        let offset = layout.shelterOffset(standingAt: .table)
        try #require(offset != .zero)

        // 潜り込み切るまで送る。
        for _ in 0..<60 {
            rig.advanceCrouch(holding: true, step: 1.0 / 60, shelterOffset: offset)
        }
        #expect(rig.crouchProgress == 1)

        let crouched = try #require(rig.root.findEntity(named: "crouch-offset"))
        #expect(crouched.position.y < 0, "目が下がっていない")
        let expectedDrop = layout.eyeHeight - layout.crouchedEyeHeight
        #expect(abs(crouched.position.y + expectedDrop) < 0.0001,
                "下がった量が \(crouched.position.y)")
        #expect(abs(crouched.position.x - offset.x) < 0.0001, "机の下へ寄っていない")
        #expect(abs(crouched.position.z - offset.z) < 0.0001, "机の下へ寄っていない")

        // 立ち位置そのものは動かさない。歩く動きと喧嘩させないため。
        #expect(rig.root.position.y == layout.eyeHeight, "立ち位置に沈み込みが混ざっている")
    }

    @Test func 姿勢を解くと元の高さに戻る() throws {
        let layout = RoomLayout.standard
        let rig = CameraRig(layout: layout)
        let offset = layout.shelterOffset(standingAt: .table)
        for _ in 0..<60 { rig.advanceCrouch(holding: true, step: 1.0 / 60, shelterOffset: offset) }
        for _ in 0..<60 { rig.advanceCrouch(holding: false, step: 1.0 / 60, shelterOffset: offset) }

        #expect(rig.crouchProgress == 0)
        let crouched = try #require(rig.root.findEntity(named: "crouch-offset"))
        #expect(crouched.position == .zero, "立ち上がり切っていない")
    }

    @Test func やり直すと姿勢も立った状態に戻る() throws {
        let layout = RoomLayout.standard
        let rig = CameraRig(layout: layout)
        let offset = layout.shelterOffset(standingAt: .table)
        for _ in 0..<60 { rig.advanceCrouch(holding: true, step: 1.0 / 60, shelterOffset: offset) }
        try #require(rig.crouchProgress == 1)

        rig.reset()

        #expect(rig.crouchProgress == 0)
        let crouched = try #require(rig.root.findEntity(named: "crouch-offset"))
        #expect(crouched.position == .zero, "前の回の姿勢が残っている")
    }

    @Test func 揺れと姿勢は別の段に乗る() throws {
        // 同じ段に書くと、揺れの毎フレームの書き込みが姿勢を消す。
        let layout = RoomLayout.standard
        let rig = CameraRig(layout: layout)
        let offset = layout.shelterOffset(standingAt: .table)
        for _ in 0..<60 { rig.advanceCrouch(holding: true, step: 1.0 / 60, shelterOffset: offset) }

        rig.shake = QuakeMotion(offset: SIMD3(0.05, 0.02, 0.03), roll: 0.01)

        let crouched = try #require(rig.root.findEntity(named: "crouch-offset"))
        #expect(crouched.position.y < 0, "揺れを当てたら姿勢が消えた")
        let shaken = try #require(rig.root.findEntity(named: "shake-offset"))
        #expect(shaken.position == SIMD3(0.05, 0.02, 0.03))
    }

    @Test func その場で立たせると間を取らずに戻る() throws {
        let layout = RoomLayout.standard
        let rig = CameraRig(layout: layout)
        let offset = layout.shelterOffset(standingAt: .table)
        for _ in 0..<60 { rig.advanceCrouch(holding: true, step: 1.0 / 60, shelterOffset: offset) }
        try #require(rig.crouchProgress == 1)

        rig.standUp()

        #expect(rig.crouchProgress == 0)
        let crouched = try #require(rig.root.findEntity(named: "crouch-offset"))
        #expect(crouched.position == .zero, "結果の裏で沈んだままになる")
    }
}
