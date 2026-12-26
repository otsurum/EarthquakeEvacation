import simd

/// 部屋と、その中に置く物の配置。
///
/// RealityKit も SwiftUI も参照しない純粋なデータに留める。そうすると「立ち位置が部屋の内側か」
/// 「物にめり込んでいないか」といった配置の妥当性を、描画なしでテストから確かめられる。
/// 長さの単位はメートル。原点は床の中央で、+y が上、+x が右、+z が手前。
nonisolated struct RoomLayout: Sendable, Equatable {
    /// 部屋に置く物。欠けたり並べ替えたりしても意味がずれないよう、連番ではなく物そのものを鍵にする。
    nonisolated enum Furnishing: String, CaseIterable, Sendable {
        case table
        case stove
        case bookshelf
        case gasValve
        case breaker
        case frontDoor
    }

    /// 直方体ひとつ。中心と各辺の長さで表す。
    nonisolated struct Box: Sendable, Equatable {
        var center: SIMD3<Float>
        var size: SIMD3<Float>

        /// 床の面で見て、点がこの箱の真上にあるか。高さは見ない。
        func coversOnFloor(_ point: SIMD3<Float>) -> Bool {
            (point.x - center.x).magnitude < size.x / 2
                && (point.z - center.z).magnitude < size.z / 2
        }
    }

    /// 置いた物ひとつ。外形と、扱うときに立つ床の位置を併せて持つ。
    nonisolated struct Placed: Sendable, Equatable {
        var furnishing: Furnishing
        var box: Box
        /// 床（y = 0）の位置で持つ。目の高さは `CameraRig` が足す。
        var standPoint: SIMD3<Float>
    }

    /// 内壁から内壁までの幅（x 方向）。
    var width: Float
    /// 内壁から内壁までの奥行き（z 方向）。
    var depth: Float
    /// 床から天井まで。
    var height: Float
    /// 床から目までの高さ。カメラ台座をこの高さに置く。
    var eyeHeight: Float
    /// 身を守る姿勢でいるときの目の高さ。
    ///
    /// 机の天板より下。頭が天板の下に入らないと「隠れた」ことにならないし、
    /// 画面でもそう見えない。
    var crouchedEyeHeight: Float
    /// 体験の開始時に立っている床の位置。
    var initialStandPoint: SIMD3<Float>
    /// 壁の厚み。内側の寸法を変えずに外へ張り出させるために使う。
    var wallThickness: Float
    /// 置いてある物。組み立ても採点もこの並び順で回るので、順序を持つ配列で持つ。
    var placedFurnishings: [Placed]

    /// 身を守る姿勢をとったときに潜り込む先。今の立ち位置からの水平のずれ。
    ///
    /// **机の前にいるときだけ、机の下へ。** 他の場所ではその場で低くなるだけにする。
    /// どこからでも潜り込めると、離れた所から机の下へ瞬間移動できてしまい、
    /// 「揺れの最中は動かない」という採点の前提と食い違う。
    nonisolated func shelterOffset(standingAt furnishing: Furnishing?) -> SIMD3<Float> {
        guard furnishing == .table,
              let table = placedFurnishings.first(where: { $0.furnishing == .table })
        else { return .zero }
        let from = table.standPoint
        let to = table.box.center
        return SIMD3(to.x - from.x, 0, to.z - from.z)
    }

    /// 本編で使う 1 部屋。玄関は +x の壁にあり、コンロは奥（-z）、机は中央やや奥。
    static let standard = RoomLayout(
        width: 5,
        depth: 4,
        height: 2.5,
        eyeHeight: 1.6,
        crouchedEyeHeight: 0.55,
        initialStandPoint: SIMD3(0, 0, 1.4),
        wallThickness: 0.1,
        placedFurnishings: [
            Placed(furnishing: .table,
                   box: Box(center: SIMD3(0, 0.36, -0.2), size: SIMD3(1.2, 0.72, 0.8)),
                   standPoint: SIMD3(0, 0, 0.9)),
            Placed(furnishing: .stove,
                   box: Box(center: SIMD3(-1.6, 0.45, -1.6), size: SIMD3(1.0, 0.9, 0.6)),
                   standPoint: SIMD3(-1.6, 0, -0.9)),
            Placed(furnishing: .bookshelf,
                   box: Box(center: SIMD3(-2.3, 0.9, 0.6), size: SIMD3(0.4, 1.8, 0.9)),
                   standPoint: SIMD3(-1.8, 0, 0.6)),
            // 元栓はコンロの足元。奥の壁際に低く付ける。
            Placed(furnishing: .gasValve,
                   box: Box(center: SIMD3(-0.7, 0.3, -1.85), size: SIMD3(0.24, 0.24, 0.12)),
                   standPoint: SIMD3(-0.7, 0, -1.2)),
            // ブレーカーは玄関の手前の壁に高く付ける。
            Placed(furnishing: .breaker,
                   box: Box(center: SIMD3(2.42, 1.75, -0.3), size: SIMD3(0.12, 0.3, 0.4)),
                   standPoint: SIMD3(1.8, 0, -0.3)),
            Placed(furnishing: .frontDoor,
                   box: Box(center: SIMD3(2.46, 1.0, 1.2), size: SIMD3(0.08, 2.0, 0.9)),
                   standPoint: SIMD3(1.8, 0, 1.2)),
        ]
    )
}
