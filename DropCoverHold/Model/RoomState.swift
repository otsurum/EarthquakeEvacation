import Foundation

/// 部屋とプレイヤーの今の有り様。行動で移り変わる。
///
/// 画面に出すのもこれ、採点に渡すのもこれ。`Entity` も `View` も参照しない。
nonisolated struct RoomState: Sendable, Equatable {
    /// 体力の満タン。
    static let fullHealth = 100

    /// コンロに火が点いているか。日常の場面なので点いた状態から始まる。
    var stoveOn = true
    /// ガスの元栓を閉めたか。
    var gasValveClosed = false
    /// ブレーカーが入っているか。
    var breakerOn = true
    /// 玄関が開いているか。
    var frontDoorOpen = false
    /// 靴を履いているか。
    var shoesOn = false

    /// ガスのにおいに気づいたか。揺れが収まった時点で知らされる。
    ///
    /// 閉めても false には戻さない。「におったことがある」は、その回に起きた事実。
    /// 元栓を閉める前にブレーカーを触ったかの判定に要る。
    var smelledGas = false

    /// 残りの体力。
    var health = fullHealth
    /// 揺れのあいだ、身を守る姿勢でいた時間。届いたフレームのぶんだけ足す。
    var postureHeld: TimeInterval = 0
    /// 揺れが始まった時点で、どの物の前に立っていたか。どこでもなければ nil。
    var standingAtShakingStart: RoomLayout.Furnishing?
    /// 玄関を出た時点の、揺れの後の段の残り秒。出なかったなら nil。
    var secondsLeftOnLeaving: TimeInterval?

    /// 今ガスが漏れているか。元栓を閉めれば止まる。
    ///
    /// においに気づいているあいだ、電気のスイッチには触らない。
    /// 出典: NITE「通電火災に注意」ほか（NOTES.md）。
    var gasLeaking: Bool { smelledGas && !gasValveClosed }
}
