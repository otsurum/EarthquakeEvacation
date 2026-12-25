import RealityKit
import UIKit

/// 部屋を箱と板だけで組み立てる。
///
/// USDZ を 1 つも使わない。モデルを外から持ち込まないので提出物は数 MB に収まり、
/// 第三者素材の説明も要らなくなる。形はすべて `MeshResource.generate*` の合成。
@MainActor enum RoomBuilder {
    /// 壁・床・天井の色。手触りの違いは粗さで出す。
    private static let shellMaterial = SimpleMaterial(
        color: UIColor(white: 0.82, alpha: 1), roughness: 0.9, isMetallic: false)
    private static let floorMaterial = SimpleMaterial(
        color: UIColor(red: 0.62, green: 0.48, blue: 0.36, alpha: 1), roughness: 0.7, isMetallic: false)
    private static let woodMaterial = SimpleMaterial(
        color: UIColor(red: 0.70, green: 0.52, blue: 0.34, alpha: 1), roughness: 0.6, isMetallic: false)
    private static let applianceMaterial = SimpleMaterial(
        color: UIColor(white: 0.30, alpha: 1), roughness: 0.4, isMetallic: true)
    private static let burnerMaterial = SimpleMaterial(
        color: UIColor(white: 0.12, alpha: 1), roughness: 0.3, isMetallic: false)
    private static let shelfMaterial = SimpleMaterial(
        color: UIColor(red: 0.54, green: 0.40, blue: 0.27, alpha: 1), roughness: 0.65, isMetallic: false)
    private static let doorMaterial = SimpleMaterial(
        color: UIColor(red: 0.45, green: 0.33, blue: 0.24, alpha: 1), roughness: 0.5, isMetallic: false)
    private static let knobMaterial = SimpleMaterial(
        color: UIColor(white: 0.75, alpha: 1), roughness: 0.2, isMetallic: true)

    /// 部屋ひと組を返す。呼び出し側はこれを `RealityView` の内容に足すだけでよい。
    static func build(_ layout: RoomLayout) -> Entity {
        InteractableComponent.registerComponent()

        let room = Entity()
        room.name = "room"
        for shell in shellPieces(of: layout) {
            room.addChild(shell)
        }
        for placed in layout.placedFurnishings {
            room.addChild(furnishing(placed.furnishing, box: placed.box, standPoint: placed.standPoint))
        }
        room.addChild(keyLight())
        return room
    }

    // MARK: - 外殻

    /// 床・天井・壁 4 枚。一人称で中に立つので、奥の 3 枚だけでなく手前の壁も要る。
    private static func shellPieces(of layout: RoomLayout) -> [Entity] {
        let t = layout.wallThickness
        let halfWidth = layout.width / 2
        let halfDepth = layout.depth / 2
        let midHeight = layout.height / 2

        return [
            solid(size: SIMD3(layout.width, t, layout.depth),
                  at: SIMD3(0, -t / 2, 0), material: floorMaterial, name: "floor"),
            solid(size: SIMD3(layout.width, t, layout.depth),
                  at: SIMD3(0, layout.height + t / 2, 0), material: shellMaterial, name: "ceiling"),
            solid(size: SIMD3(layout.width + 2 * t, layout.height, t),
                  at: SIMD3(0, midHeight, -halfDepth - t / 2), material: shellMaterial, name: "wall-back"),
            solid(size: SIMD3(layout.width + 2 * t, layout.height, t),
                  at: SIMD3(0, midHeight, halfDepth + t / 2), material: shellMaterial, name: "wall-front"),
            solid(size: SIMD3(t, layout.height, layout.depth + 2 * t),
                  at: SIMD3(-halfWidth - t / 2, midHeight, 0), material: shellMaterial, name: "wall-left"),
            solid(size: SIMD3(t, layout.height, layout.depth + 2 * t),
                  at: SIMD3(halfWidth + t / 2, midHeight, 0), material: shellMaterial, name: "wall-right"),
        ]
    }

    // MARK: - 置く物

    /// 1 つの物。見た目は子に分けて組み、当たり判定とタップの受け口は親にまとめる。
    ///
    /// 当たり判定を親の外形ひとつにしておくと、机の脚の隙間を狙わなくてもタップが通る。
    /// 机の下に入る動き（Phase 4）はカメラを動かすだけで物理を使わないので、この箱に邪魔されない。
    private static func furnishing(
        _ furnishing: RoomLayout.Furnishing,
        box: RoomLayout.Box,
        standPoint: SIMD3<Float>
    ) -> Entity {
        let entity = Entity()
        entity.name = furnishing.rawValue
        entity.position = box.center

        for part in parts(of: furnishing, size: box.size) {
            entity.addChild(part)
        }

        entity.components.set(InteractableComponent(furnishing: furnishing, standPoint: standPoint))
        entity.components.set(CollisionComponent(shapes: [.generateBox(size: box.size)]))
        entity.components.set(InputTargetComponent())
        entity.components.set(HoverEffectComponent())
        return entity
    }

    /// 物ごとの見た目。位置は親（物の中心）からの相対で置く。
    private static func parts(of furnishing: RoomLayout.Furnishing, size: SIMD3<Float>) -> [Entity] {
        switch furnishing {
        case .table:
            return tableParts(size: size)
        case .stove:
            return stoveParts(size: size)
        case .bookshelf:
            return bookshelfParts(size: size)
        case .gasValve:
            return gasValveParts(size: size)
        case .breaker:
            return breakerParts(size: size)
        case .frontDoor:
            return doorParts(size: size)
        }
    }

    /// 天板と 4 本の脚。下に空間があることが見て分かる形にする。
    private static func tableParts(size: SIMD3<Float>) -> [Entity] {
        let topThickness: Float = 0.05
        let legThickness: Float = 0.06
        let legHeight = size.y - topThickness
        let legInset = legThickness / 2 + 0.02
        let legX = size.x / 2 - legInset
        let legZ = size.z / 2 - legInset

        var parts = [solid(size: SIMD3(size.x, topThickness, size.z),
                           at: SIMD3(0, size.y / 2 - topThickness / 2, 0),
                           material: woodMaterial, name: "table-top")]
        for x in [-legX, legX] {
            for z in [-legZ, legZ] {
                parts.append(solid(
                    size: SIMD3(legThickness, legHeight, legThickness),
                    at: SIMD3(x, -topThickness / 2, z),
                    material: woodMaterial, name: "table-leg"))
            }
        }
        return parts
    }

    /// 本体と、天板に並ぶ 2 口のバーナー。火の始末の的になる。
    private static func stoveParts(size: SIMD3<Float>) -> [Entity] {
        let burnerRadius: Float = 0.11
        let burnerHeight: Float = 0.02
        var parts = [solid(size: size, at: .zero, material: applianceMaterial, name: "stove-body")]
        for x in [-size.x / 4, size.x / 4] {
            let burner = ModelEntity(
                mesh: .generateCylinder(height: burnerHeight, radius: burnerRadius),
                materials: [burnerMaterial])
            burner.name = "stove-burner"
            burner.position = SIMD3(x, size.y / 2 + burnerHeight / 2, 0)
            parts.append(burner)
        }
        return parts
    }

    /// 側板 2 枚と棚板 4 枚。背が高くて上が重いことが形で分かるようにする。
    ///
    /// 倒れたときの見た目は `QuakeDirector` が親ごと回して作る。部品は組んだままでよい。
    private static func bookshelfParts(size: SIMD3<Float>) -> [Entity] {
        let panel: Float = 0.03
        var parts: [Entity] = []
        for z in [-(size.z / 2 - panel / 2), size.z / 2 - panel / 2] {
            parts.append(solid(
                size: SIMD3(size.x, size.y, panel),
                at: SIMD3(0, 0, z), material: shelfMaterial, name: "shelf-side"))
        }
        // 棚板は上下の端と、間を 2 枚。
        let levels = [-0.5, -0.17, 0.17, 0.5].map { Float($0) * size.y }
        for y in levels {
            parts.append(solid(
                size: SIMD3(size.x, panel, size.z - 2 * panel),
                at: SIMD3(0, y, 0), material: shelfMaterial, name: "shelf-board"))
        }
        return parts
    }

    /// 配管とコック。ひねる向きが分かるよう、取っ手を横に突き出す。
    private static func gasValveParts(size: SIMD3<Float>) -> [Entity] {
        let pipe = ModelEntity(
            mesh: .generateCylinder(height: size.y, radius: size.z / 3),
            materials: [applianceMaterial])
        pipe.name = "valve-pipe"

        let handle = ModelEntity(
            mesh: .generateBox(size: SIMD3(size.x, size.y / 5, size.z / 4)),
            materials: [burnerMaterial])
        handle.name = "valve-handle"
        handle.position = SIMD3(0, size.y / 4, 0)

        return [pipe, handle]
    }

    /// 盤の箱と、入り切りのレバー。
    private static func breakerParts(size: SIMD3<Float>) -> [Entity] {
        let panel = solid(
            size: SIMD3(size.x * 0.6, size.y, size.z),
            at: .zero, material: applianceMaterial, name: "breaker-panel")

        let lever = solid(
            size: SIMD3(size.x * 0.5, size.y / 3, size.z / 4),
            at: SIMD3(size.x * 0.4, 0, 0), material: burnerMaterial, name: "breaker-lever")

        return [panel, lever]
    }

    /// 扉板とノブ。壁から室内へ少し張り出させてあるので、内側から面が見える。
    private static func doorParts(size: SIMD3<Float>) -> [Entity] {
        let knob = ModelEntity(mesh: .generateSphere(radius: 0.04), materials: [knobMaterial])
        knob.name = "door-knob"
        knob.position = SIMD3(-size.x / 2 - 0.02, 0, size.z / 2 - 0.12)
        return [
            solid(size: size, at: .zero, material: doorMaterial, name: "door-panel"),
            knob,
        ]
    }

    // MARK: - 照明

    /// 斜め上からの 1 灯。影が出ると、机の下が「潜れる場所」として読める。
    private static func keyLight() -> Entity {
        let light = DirectionalLight()
        light.name = "key-light"
        light.light.intensity = 2200
        light.light.color = UIColor(red: 1.0, green: 0.97, blue: 0.9, alpha: 1)
        light.shadow = DirectionalLightComponent.Shadow()
        light.look(at: SIMD3(0, 0, 0), from: SIMD3(1.8, 3.2, 2.2), relativeTo: nil)
        return light
    }

    // MARK: - 部品

    /// 箱ひとつ。見た目だけを持ち、当たり判定は持たない。
    private static func solid(
        size: SIMD3<Float>,
        at position: SIMD3<Float>,
        material: SimpleMaterial,
        name: String
    ) -> ModelEntity {
        let entity = ModelEntity(mesh: .generateBox(size: size), materials: [material])
        entity.name = name
        entity.position = position
        return entity
    }
}
