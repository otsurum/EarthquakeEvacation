import Foundation

/// 体験の進み具合。
///
/// **時刻の差をそのまま足さない。** 画面が描かれて 1 回届くごとに、1 周期ぶんを上限として数える。
/// こうしないと、背面に回っていた時間やカクついた時間まで経過に入り、
/// 戻ってきた瞬間に段が飛ぶ。届かなかったぶんは数えないのが正しい。
///
/// 経過は段ごとに 0 から数え直す。「何を待っているか」が変われば基準点も変える。
nonisolated struct Timeline: Sendable {
    /// 1 回の更新で数える上限。30 fps 1 コマぶん。
    static let maximumStep: TimeInterval = 1.0 / 30

    private(set) var phase: GamePhase
    /// 今の段に入ってからの、届いたぶんの経過。
    private(set) var elapsedInPhase: TimeInterval

    init() {
        phase = .notice
        elapsedInPhase = 0
    }

    /// 今の段の残り。操作を待つ段では nil。
    var remainingInPhase: TimeInterval? {
        guard let duration = phase.duration else { return nil }
        return max(0, duration - elapsedInPhase)
    }

    /// 届いた 1 回ぶんを数える。どれだけ大きい値が来ても上限までしか進まない。
    ///
    /// 実際に数えた秒を返す。姿勢を保っていた時間も、同じ刻みで数えるために使う。
    @discardableResult
    mutating func advance(by step: TimeInterval) -> TimeInterval {
        guard step.isFinite, step > 0, phase.duration != nil else { return 0 }

        let allowed = min(step, Self.maximumStep)
        var remainder = allowed
        while let duration = phase.duration, let next = phase.next {
            let left = duration - elapsedInPhase
            guard remainder >= left else { break }
            remainder -= left
            phase = next
            elapsedInPhase = 0
        }
        // 操作を待つ段まで来たら、越えたあまりは捨てる。待つ段は経過を数えない。
        guard phase.duration != nil else { return allowed - remainder }
        elapsedInPhase += remainder
        return allowed
    }

    /// 告知を読み終えて体験を始める。
    mutating func start() {
        guard phase == .notice else { return }
        enter(.daily)
    }

    /// 玄関から出て終える。やり残しがあっても受け付ける。
    ///
    /// 揺れの最中に飛び出した場合もここを通る。出られないことにすると、
    /// 「揺れの最中に外へ出ない」という戒めを体験する道がどこにも無くなる。
    /// それが正しくなかったことは採点のほうで伝える。
    mutating func evacuate() {
        guard phase == .shaking || phase == .aftermath else { return }
        enter(.result)
    }

    /// 体力が尽きて動けなくなった。
    ///
    /// 今のところ被害が出るのは揺れの最中だけ（倒れてくる本棚）。揺れの後に割れた硝子などで
    /// 減る道を作るときに、その行動と一緒にここを広げる。
    mutating func incapacitate() {
        guard phase == .shaking else { return }
        enter(.result)
    }

    /// 最初からやり直す。
    mutating func restart() {
        enter(.notice)
    }

    private mutating func enter(_ phase: GamePhase) {
        self.phase = phase
        elapsedInPhase = 0
    }
}
