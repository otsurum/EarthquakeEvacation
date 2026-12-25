import Foundation
import RealityKit
import simd

/// 部屋の側で起きる揺れの出来事。本棚の転倒と粉塵。
///
/// 起きる時刻も倒れる先も `QuakeHazard` が決め打ちで持つ。物理に任せると毎回ちがう倒れ方になり、
/// 「本棚のそばに居たのが悪かった」と後から言えなくなる。
@MainActor final class QuakeDirector {
    /// 倒れ切るまでの時間。
    private static let toppleDuration: TimeInterval = 0.7
    /// 揺れが山のときに舞う埃の量。
    private static let maximumBirthRate: Float = 420
    /// 埃の量を刻む段数。立ち上がりと収まりのあいだ毎フレーム値が変わるので、
    /// この刻みに丸めてから当てる。見た目は変わらず、差し替えの回数だけ減る。
    private static let birthRateSteps: Float = 16

    /// 倒れる本棚ひと組。
    private struct Topple {
        var shelf: RoomLayout.Placed
        var entity: Entity
        var standing: Transform
        var fallen: Transform
    }

    /// 配置に本棚が無ければ nil。転倒が起きないだけで、揺れそのものは続く。
    private let topple: Topple?
    private let dust: Entity
    private var hasToppled = false
    /// 今出している埃の量。毎フレーム呼ばれるので、変わらないときは触らない。
    private var birthRate: Float = 0

    init(room: Entity, layout: RoomLayout) {
        topple = Self.makeTopple(room: room, layout: layout)
        dust = Self.makeDust(for: layout)
        room.addChild(dust)
    }

    /// 揺れの最中に毎フレーム呼ぶ。
    ///
    /// 本棚が倒れてプレイヤーが下敷きになった瞬間だけ、失う体力を返す。
    /// 同じ転倒で二度取らないよう、返すのは一度きり。
    func update(
        elapsed: TimeInterval,
        duration: TimeInterval,
        topplesFurniture: Bool,
        playerStandPoint: SIMD3<Float>
    ) -> Int? {
        // 埃の量は揺れの移り変わりに合わせる。揺れの強さの設定では減らさない。
        // 設定を 0 にしても、何が起きているかは見えていなければならない。
        let share = (QuakeCurve.envelope(at: elapsed, duration: duration) * Self.birthRateSteps)
            .rounded() / Self.birthRateSteps
        emit(birthRate: share * Self.maximumBirthRate)

        guard topplesFurniture, !hasToppled,
              elapsed >= QuakeHazard.bookshelfTopplesAt, let topple else { return nil }
        hasToppled = true

        _ = topple.entity.move(
            to: topple.fallen, relativeTo: topple.entity.parent,
            duration: Self.toppleDuration, timingFunction: .easeIn)

        let caught = QuakeHazard.fallZone(of: topple.shelf).coversOnFloor(playerStandPoint)
        return caught ? QuakeHazard.bookshelfDamage : nil
    }

    /// 揺れていない状態に戻す。埃を止めるだけで、倒れた物はそのまま。
    func settle() {
        emit(birthRate: 0)
    }

    /// やり直し。本棚を立て直して、次の回でまた倒れるようにする。
    func reset() {
        settle()
        hasToppled = false
        guard let topple else { return }
        topple.entity.stopAllAnimations()
        topple.entity.transform = topple.standing
    }

    // MARK: - 埃

    private func emit(birthRate: Float) {
        guard birthRate != self.birthRate,
              var emitter = dust.components[ParticleEmitterComponent.self] else { return }
        self.birthRate = birthRate
        emitter.isEmitting = birthRate > 0
        emitter.mainEmitter.birthRate = birthRate
        dust.components.set(emitter)
    }

    // MARK: - 組み立て

    private static func makeTopple(room: Entity, layout: RoomLayout) -> Topple? {
        guard let shelf = layout.placedFurnishings.first(where: { $0.furnishing == .bookshelf }),
              let entity = room.findEntity(named: RoomLayout.Furnishing.bookshelf.rawValue)
        else { return nil }

        return Topple(
            shelf: shelf,
            entity: entity,
            standing: Transform(translation: shelf.box.center),
            fallen: fallenTransform(of: shelf))
    }

    /// 倒れ切った姿勢。背の高さぶん前へ倒れ、上を向いていた面が倒れる向きを向く。
    private static func fallenTransform(of shelf: RoomLayout.Placed) -> Transform {
        let direction = QuakeHazard.fallDirection(of: shelf)
        // 上（+y）を倒れる向きへ持っていく回転。軸は両者の外積。
        let axis = cross(SIMD3<Float>(0, 1, 0), direction)
        let rotation = simd_quatf(angle: .pi / 2, axis: normalize(axis))
        return Transform(rotation: rotation, translation: QuakeHazard.fallZone(of: shelf).center)
    }

    /// 天井あたりから降る埃。揺れのあいだだけ出す。
    private static func makeDust(for layout: RoomLayout) -> Entity {
        var emitter = ParticleEmitterComponent()
        emitter.emitterShape = .box
        emitter.emitterShapeSize = SIMD3(layout.width * 0.9, 0.1, layout.depth * 0.9)
        emitter.birthLocation = .volume
        emitter.isEmitting = false
        emitter.mainEmitter.birthRate = 0
        emitter.mainEmitter.size = 0.012
        emitter.mainEmitter.sizeVariation = 0.008
        emitter.mainEmitter.lifeSpan = 2.4
        emitter.mainEmitter.lifeSpanVariation = 0.8
        emitter.mainEmitter.opacityCurve = .gradualFadeInOut
        emitter.speed = 0.18
        emitter.speedVariation = 0.12
        emitter.emissionDirection = SIMD3(0, -1, 0)

        let entity = Entity()
        entity.name = "dust"
        entity.position = SIMD3(0, layout.height - 0.15, 0)
        entity.components.set(emitter)
        return entity
    }
}
