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
    @State private var director: QuakeDirector?
    /// ドラッグを始めた時点の向き。途中の移動量はここからの差分で当てる。
    @State private var lookAtDragStart: LookAngles?

    var body: some View {
        RealityView { content in
            let room = RoomBuilder.build(layout)
            let rig = CameraRig(layout: layout)
            content.camera = .virtual
            content.environment = .default
            content.entities.append(room)
            content.entities.append(rig.root)
            self.rig = rig
            self.director = QuakeDirector(room: room, layout: layout)
        }
        .gesture(lookGesture)
        .gesture(moveGesture)
        .overlay { ticker }
        .ignoresSafeArea()
        .onChange(of: session.phase) { _, phase in
            // 揺れの段を出たら必ず止める。ここが唯一の止め役。
            //
            // `advance(to:)` の中に後始末を置いても走る保証が無い。体力が尽きると
            // その場で結果へ移り、結果は操作を待つ段なので計時係ごと外れる。
            // 残しておくと、結果画面の裏で部屋が傾いたまま埃が降り続ける。
            guard phase != .shaking else { return }
            rig?.shake = .still
            director?.settle()
            // 計時係が外れる段では姿勢が途中で固まる。間を取らずに立たせる。
            if phase.duration == nil { rig?.standUp() }

            // やり直したら、前の回の立ち位置も向きも倒れた本棚も持ち越さない。
            guard phase == .notice else { return }
            rig?.reset()
            director?.reset()
        }
    }

    /// 計時を進め、その時刻の揺れを場に当てる係。
    ///
    /// 画面が 1 コマ描かれるごとに 1 回届く。背面に回れば届かなくなり、そのあいだは進まない。
    /// 時刻の差を数えてよい量は `Timeline` が決めるので、ここでは時刻を渡すだけにする。
    /// 操作を待つ段では載せない。
    ///
    /// 中身は `Color.clear` だけにしてある。毎コマ作り直されるのはこの 1 枚で、
    /// 部屋も HUD も巻き込まれない。
    @ViewBuilder private var ticker: some View {
        if session.phase.duration != nil {
            TimelineView(.animation) { context in
                Color.clear
                    .onChange(of: context.date, initial: true) { _, date in
                        advance(to: date)
                    }
            }
            .allowsHitTesting(false)
        }
    }

    /// 1 コマぶん進め、揺れの最中ならその時刻の揺れを当てる。
    ///
    /// 止めるほうは受け持たない。`onChange(of: session.phase)` が引き受ける。
    private func advance(to date: Date) {
        let step = session.tick(at: date)
        // 状態を見るのは進めた後。進めた結果どの段に居るかで、当てるものが変わる。
        guard let rig, let director else { return }

        // 姿勢の動きは揺れの段に限らない。揺れが収まって姿勢が解けたぶんも、
        // ここを通って立ち上がる。だから揺れの判定より前に置く。
        rig.advanceCrouch(
            holding: session.holdingPosture,
            step: step,
            shelterOffset: layout.shelterOffset(standingAt: session.standingAt))

        guard session.phase == .shaking,
              let duration = GamePhase.shaking.duration
        else { return }

        let elapsed = session.elapsedInPhase
        rig.shake = QuakeCurve.motion(
            at: elapsed, duration: duration, intensity: session.shakeIntensity)

        if let damage = director.update(
            elapsed: elapsed, duration: duration,
            topplesFurniture: session.shakeStrength.topplesFurniture,
            playerStandPoint: session.standPoint) {
            session.takeDamage(damage)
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

    /// タップした物の立ち位置へ移る。そこで何が出来るかは `HUDView` のパレットが出す。
    private var moveGesture: some Gesture {
        SpatialTapGesture()
            .targetedToAnyEntity()
            .onEnded { value in
                guard let rig, let target = value.entity.nearestInteractable() else { return }
                rig.move(toStandPoint: target.standPoint, duration: Self.moveDuration)
                // 立ち位置は被害の判定と行動パレットの両方に使う。
                // 画面側と session 側で食い違わせない。
                session.move(to: target.furnishing, standPoint: target.standPoint)
            }
    }
}

#Preview {
    RoomView(session: GameSession())
}
