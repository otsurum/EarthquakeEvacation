import Foundation
import RealityKit

/// 一人称カメラの台座。
///
/// 段を分けて責務を切る。`root` が部屋のどこに立っているか（立ったときの目の高さ込み）、
/// `crouchOffset` が身を守る姿勢のぶんの沈み込み、`shakeOffset` が揺れの振れ、
/// `lookPivot` がどちらを向いているか、その子がカメラ本体。
///
/// しゃがみを `root` と別の段にしてあるのは、`root` が歩く動きで `move(to:)` に
/// 握られているから。同じ段に両方を書くと、歩いている最中にしゃがめない。
///
/// `root` は回転を持たないので、`crouchOffset` に書く水平のずれはそのまま部屋の軸で効く。
/// 向きを変えても潜り込む先は変わらない。
///
/// 振れを視線より上の段に置くのは、揺れが部屋の向きで起きるものだからで、
/// 向いている方角で揺れ方が変わってはおかしい。逆に傾きは見え方そのものなので、
/// 視線より下、カメラ自身に掛ける。
@MainActor final class CameraRig {
    /// `RealityView` の内容に足す側。立ち位置を動かすのもこれ。
    let root: Entity

    private let crouchOffset: Entity
    private let shakeOffset: Entity
    private let lookPivot: Entity
    private let camera: PerspectiveCamera
    private let eyeHeight: Float
    private let crouchedEyeHeight: Float
    private let initialStandPoint: SIMD3<Float>

    /// しゃがみの進み具合。0 が立っている、1 がしゃがみ切っている。
    private(set) var crouchProgress: Float = 0

    init(layout: RoomLayout) {
        eyeHeight = layout.eyeHeight
        crouchedEyeHeight = layout.crouchedEyeHeight
        initialStandPoint = layout.initialStandPoint

        camera = PerspectiveCamera()
        camera.name = "camera"
        camera.camera.fieldOfViewInDegrees = 70

        lookPivot = Entity()
        lookPivot.name = "look-pivot"
        lookPivot.addChild(camera)

        shakeOffset = Entity()
        shakeOffset.name = "shake-offset"
        shakeOffset.addChild(lookPivot)

        crouchOffset = Entity()
        crouchOffset.name = "crouch-offset"
        crouchOffset.addChild(shakeOffset)

        root = Entity()
        root.name = "camera-rig"
        root.addChild(crouchOffset)
        root.position = Self.eyePosition(standingAt: initialStandPoint, eyeHeight: eyeHeight)
    }

    /// 開始位置と正面に戻す。やり直したときに前の回の立ち位置が残らないようにする。
    func reset() {
        root.stopAllAnimations()
        root.position = Self.eyePosition(standingAt: initialStandPoint, eyeHeight: eyeHeight)
        look = LookAngles()
        shake = .still
        standUp()
    }

    /// 姿勢をその場で解く。間を取らずに立たせる。
    ///
    /// 計時係が外れる段（`duration` が nil の段）へ入ると `advanceCrouch` が呼ばれなくなる。
    /// 揺れの最中に玄関から飛び出した回と、体力が尽きた回は揺れの段から直に結果へ移るので、
    /// 間を取って戻す相手が居ない。結果の裏の部屋で沈んだままにしないための止め役。
    func standUp() {
        crouchProgress = 0
        guard crouchOffset.position != .zero else { return }
        crouchOffset.position = .zero
    }

    /// 身を守る姿勢を、届いた 1 コマぶんだけ進める。
    ///
    /// 目の高さが下がると同時に、`shelterOffset` のぶんだけ水平にも寄る。
    /// 机の前なら机の下へ潜り込み、それ以外の場所では `.zero` が渡るので低くなるだけ。
    ///
    /// 手を離せば同じ速さで戻る。段が変わって姿勢が解けたときも、ここを通って立ち上がる。
    func advanceCrouch(holding: Bool, step: TimeInterval, shelterOffset: SIMD3<Float>) {
        crouchProgress = CrouchCurve.advance(crouchProgress, toward: holding, step: step)
        let share = CrouchCurve.eased(at: crouchProgress)
        let target = SIMD3(
            shelterOffset.x * share,
            -max(0, eyeHeight - crouchedEyeHeight) * share,
            shelterOffset.z * share)
        // 毎フレーム呼ばれる。変わっていないときに触らない。
        guard target != crouchOffset.position else { return }
        crouchOffset.position = target
    }

    /// 今の向き。書き込むとカメラに反映される。
    var look: LookAngles = LookAngles() {
        didSet { lookPivot.orientation = look.orientation }
    }

    /// 今の揺れ。書き込むと振れと傾きに反映される。
    var shake: QuakeMotion = .still {
        didSet {
            // 毎フレーム書き込まれる。変わっていないときに触らない。
            guard shake != oldValue else { return }
            shakeOffset.position = shake.offset
            camera.orientation = simd_quatf(angle: shake.roll, axis: SIMD3(0, 0, 1))
        }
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
