import Foundation

/// 取りこぼした行動の解説。**この作品の本体。**
///
/// 点数は読んでもらうための動機づけで、「なぜそうするのか」が 1〜2 文で残ることのほうが
/// 目的に適う。だから画面の中ではなく、テストの届くところに置いてある。
///
/// **各文には出典がある（NOTES.md）。出典を挙げられない内容は書かない。**
/// どの文がどの資料から来ているかは、下のコメントに記してある。
///
/// `LocalizedStringResource` を返すのは、文言を String Catalog に置いたまま、
/// テストから中身を読めるようにするため。SwiftUI には依存しない。
nonisolated enum ScoreAdvice {
    /// なぜその行動が要るのか。
    static func text(for item: ScoreBreakdown.Item) -> LocalizedStringResource {
        switch item {
        case .safeSpot:
            // FEMA / USGS / ShakeOut。揺れの最中に動かない。
            "Get under a sturdy table before the shaking starts, and stay there. Crossing a room that is already moving is how people are hurt, so the time to move is before it begins."
        case .posture:
            // ShakeOut / FEMA。倒れてくる物が怪我の主な原因。
            "Drop to your hands and knees, cover your head and neck, and hold on until it stops. Falling furniture is one of the main causes of injury."
        case .fire:
            // 消防庁 地震火災対策。同時多発火災で消防力が不足する。
            "Check for fire as soon as the shaking stops, and put it out while it is still small enough to handle."
        case .gas:
            // NITE。避難時に余裕があれば元栓を閉める。
            "Close the gas valve before you leave, if you have the time. Gas that is still flowing only needs one spark to find."
        case .breaker:
            // 消防庁 消防白書・消防研究センター。通電火災。
            "Turn the breaker off before you leave. When power returns to a house with damaged wiring or appliances, it can start a fire long afterwards, with nobody there."
        case .exit:
            // 内閣府防災「③おちついて戸を開け、出口を確保」。
            // 戸が開かなくなる点は震度に関する検討会報告書（気象庁・消防庁）。
            "Open the door once the shaking has stopped: a frame bent by the shaking can jam shut and trap you. Walk, do not run — furniture and broken glass are on the floor now."
        case .shoes:
            // 米国赤十字。ガラスによる怪我は地震後にもっとも多いもののひとつ。
            "Put sturdy shoes on as soon as the shaking stops. Broken glass and debris are on the ground, and glass is one of the most common ways people are hurt afterwards."
        }
    }

    /// なぜそれをしてはいけないのか。
    static func text(for penalty: ScoreBreakdown.Penalty) -> LocalizedStringResource {
        switch penalty {
        case .fireDuringShaking:
            "Your own safety comes before the stove. A big quake is usually over in about a minute, and the fire can wait that long — crossing the room during it cannot."
        case .outsideDuringShaking:
            "Never run outside while it is still shaking. Tiles, glass and signs come off buildings, and the ground just outside a door is where they land."
        case .switchWhileGasLeaking:
            // NITE。火を付けたり、換気扇や電気のスイッチに触れたりしない。
            "While you can smell gas, leave every switch alone, the breaker included. Flipping one makes a small spark, which is all a leak is waiting for. Close the valve first."
        }
    }
}
