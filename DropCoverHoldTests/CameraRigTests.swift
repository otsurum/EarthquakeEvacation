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
}
