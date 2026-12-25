import Foundation
import simd

/// 揺れで起きる危険。どこに居ると何を食らうか。
///
/// 物理に任せず、起きる時刻も倒れる先も決め打ちにする。毎回同じに起きないと、
/// 「本棚のそばに居たのが悪かった」と後から言えなくなる。
nonisolated enum QuakeHazard {
    /// 本棚が倒れる時刻（揺れが始まってからの秒数）。立ち上がりの山に重ねる。
    static let bookshelfTopplesAt: TimeInterval = 6
    /// 倒れた本棚の下敷きになったときに失う体力。
    static let bookshelfDamage = 60
    /// 倒れた本棚が床で占める厚み。
    static let fallenThickness: Float = 0.4

    /// 倒れる向き。壁に背を向けて置いてあるので、部屋の中心へ向かって倒れる。
    ///
    /// 背の面は、水平な 2 辺のうち薄いほうで決まる。
    ///
    /// 出典: 消防庁「地震防災マニュアル 家具の固定」
    /// <https://www.fdma.go.jp/relocation/bousai_manual/pre/preparation123.html>
    /// ——「壁を背にした家具は前方に倒れてきますから、就寝位置は、家具の高さ分だけ離れるか、
    /// 家具の脇に決めた方が安全です」。
    static func fallDirection(of shelf: RoomLayout.Placed) -> SIMD3<Float> {
        let box = shelf.box
        if box.size.x <= box.size.z {
            return SIMD3(box.center.x < 0 ? 1 : -1, 0, 0)
        }
        return SIMD3(0, 0, box.center.z < 0 ? 1 : -1)
    }

    /// 倒れた本棚が覆う床の範囲。背の高さぶん前へ倒れる。
    ///
    /// 「家具の高さ分だけ離れる」が安全な距離だという上の案内を、そのまま届く範囲にしている。
    static func fallZone(of shelf: RoomLayout.Placed) -> RoomLayout.Box {
        let box = shelf.box
        let direction = fallDirection(of: shelf)
        let reach = box.size.y

        // 背面ではなく前面から倒れ始める。
        let halfDepth = (direction.x.magnitude * box.size.x + direction.z.magnitude * box.size.z) / 2
        let front = box.center + direction * halfDepth
        let center = front + direction * (reach / 2)

        let alongX = direction.x.magnitude > 0
        return RoomLayout.Box(
            center: SIMD3(center.x, fallenThickness / 2, center.z),
            size: SIMD3(
                alongX ? reach : box.size.x,
                fallenThickness,
                alongX ? box.size.z : reach))
    }
}
