import RealityKit
import SwiftUI

/// 部屋を一人称で見る画面。ドラッグで見回し、物をタップするとその前へ寄る。
struct RoomView: View {
    /// ドラッグ 1 ポイントあたり何ラジアン回すか。iPad の端から端まで振って半周ほどになる量。
    private static let radiansPerPoint: Float = 0.006
    /// 立ち位置を移るのにかける時間。
    private static let moveDuration: TimeInterval = 0.4
    /// この距離を超えてから見回しを始める。超えなければタップとして扱われる。
    private static let lookThreshold: CGFloat = 10

    let session: GameSession

    private let layout = RoomLayout.standard

    @State private var rig: CameraRig?
    /// ドラッグを始めた時点の向き。途中の移動量はここからの差分で当てる。
    @State private var lookAtDragStart: LookAngles?

    var body: some View {
        RealityView { content in
            let rig = CameraRig(layout: layout)
            content.camera = .virtual
            content.environment = .default
            content.entities.append(RoomBuilder.build(layout))
            content.entities.append(rig.root)
            self.rig = rig
        }
        .gesture(lookGesture)
        .gesture(moveGesture)
        .ignoresSafeArea()
        .onChange(of: session.phase) { _, phase in
            // やり直したら、前の回の立ち位置と向きを持ち越さない。
            if phase == .notice { rig?.reset() }
        }
    }

    /// 見回し。右へ引けば右を向き、下へ引けば下を向く。上下は `LookAngles` が端で止める。
    private var lookGesture: some Gesture {
        DragGesture(minimumDistance: Self.lookThreshold)
            .onChanged { value in
                guard let rig else { return }
                let base = lookAtDragStart ?? rig.look
                lookAtDragStart = base
                rig.look = base.turned(
                    yaw: -Float(value.translation.width) * Self.radiansPerPoint,
                    pitch: -Float(value.translation.height) * Self.radiansPerPoint)
            }
            .onEnded { _ in
                lookAtDragStart = nil
            }
    }

    /// タップした物の立ち位置へ移る。
    private var moveGesture: some Gesture {
        SpatialTapGesture()
            .targetedToAnyEntity()
            .onEnded { value in
                guard let rig, let target = value.entity.nearestInteractable() else { return }
                rig.move(toStandPoint: target.standPoint, duration: Self.moveDuration)
                // 玄関から出られるのは揺れが収まってから。`Timeline` 側でも段を見ている。
                if target.furnishing == .frontDoor {
                    session.evacuate()
                }
            }
    }
}

#Preview {
    RoomView(session: GameSession())
}
