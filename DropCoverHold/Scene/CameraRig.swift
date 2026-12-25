import Foundation
import RealityKit

/// 一人称カメラの台座。
///
/// 段を分けて責務を切る。`root` が部屋のどこに立っているか（目の高さ込み）、
/// `lookPivot` がどちらを向いているか、その子がカメラ本体。
/// 揺れはこの間にもう 1 段入れて受け持たせる（Phase 3）ので、ここには混ぜない。
@MainActor final class CameraRig {
    /// `RealityView` の内容に足す側。立ち位置を動かすのもこれ。
    let root: Entity

    private let lookPivot: Entity
    private let eyeHeight: Float
    private let initialStandPoint: SIMD3<Float>

    init(layout: RoomLayout) {
        eyeHeight = layout.eyeHeight
        initialStandPoint = layout.initialStandPoint

        let camera = PerspectiveCamera()
        camera.name = "camera"
        camera.camera.fieldOfViewInDegrees = 70

        lookPivot = Entity()
        lookPivot.name = "look-pivot"
        lookPivot.addChild(camera)

        root = Entity()
        root.name = "camera-rig"
        root.addChild(lookPivot)
        root.position = Self.eyePosition(standingAt: initialStandPoint, eyeHeight: eyeHeight)
    }

    /// 開始位置と正面に戻す。やり直したときに前の回の立ち位置が残らないようにする。
    func reset() {
        root.stopAllAnimations()
        root.position = Self.eyePosition(standingAt: initialStandPoint, eyeHeight: eyeHeight)
        look = LookAngles()
    }

    /// 今の向き。書き込むとカメラに反映される。
    var look: LookAngles = LookAngles() {
        didSet { lookPivot.orientation = look.orientation }
    }

    /// 床の位置へ歩いて移る。立ち位置だけが動き、向きはそのまま。
    func move(toStandPoint standPoint: SIMD3<Float>, duration: TimeInterval) {
        let target = Transform(
            scale: root.transform.scale,
            rotation: root.transform.rotation,
            translation: Self.eyePosition(standingAt: standPoint, eyeHeight: eyeHeight))
        _ = root.move(to: target, relativeTo: root.parent, duration: duration, timingFunction: .easeInOut)
    }

    /// 床の位置に立ったときの目の位置。立ち位置は床（y = 0）で持ち、高さはここでだけ足す。
    private static func eyePosition(standingAt standPoint: SIMD3<Float>, eyeHeight: Float) -> SIMD3<Float> {
        SIMD3(standPoint.x, standPoint.y + eyeHeight, standPoint.z)
    }
}
