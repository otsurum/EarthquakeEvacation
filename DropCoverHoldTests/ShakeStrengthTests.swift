import Testing
@testable import DropCoverHold

/// 揺れの強さの段。名前と実際の振れ幅が食い違っていないかを見る。
@Suite struct ShakeStrengthTests {
    @Test func 段は弱いほうから並んでいる() {
        let steps = ShakeStrength.allCases
        #expect(steps.first == ShakeStrength.none)
        #expect(steps.last == .full)

        for (weaker, stronger) in zip(steps, steps.dropFirst()) {
            #expect(weaker.intensity < stronger.intensity,
                    "\(weaker) が \(stronger) より弱くない")
        }
    }

    @Test func 強さは0から1に収まる() {
        for strength in ShakeStrength.allCases {
            #expect(strength.intensity >= 0)
            #expect(strength.intensity <= 1)
            #expect(strength.intensity.isFinite)
        }
    }

    @Test func 揺らさない段は本当に0() {
        // 0 でも最後まで通ることが Phase 3 の要件。わずかに残っていては意味がない。
        #expect(ShakeStrength.none.intensity == 0)
    }

    @Test func いちばん弱い段は全開の十分の一あたりまで落ちている() {
        // 等間隔に割ると全開の 3 分の 1 残り、「弱め」を選んだ人には強すぎた。
        // 目視で確かめたうえでこの範囲に決めている。
        #expect(ShakeStrength.gentle.intensity <= 0.15,
                "いちばん弱い段が強すぎる")
        #expect(ShakeStrength.gentle.intensity > 0,
                "弱めたいだけの人の揺れが消えている")
    }

    @Test func 段ごとにはっきり差がある() {
        // 隣り合う段が見分けられないと、選ぶ意味がなくなる。
        let shaking = ShakeStrength.allCases.filter { $0 != .none }
        for (weaker, stronger) in zip(shaking, shaking.dropFirst()) {
            #expect(stronger.intensity >= weaker.intensity * 2,
                    "\(weaker) と \(stronger) の差が小さい")
        }
    }

    @Test func 家具が倒れるのは全開のときだけ() {
        #expect(ShakeStrength.full.topplesFurniture)
        #expect(!ShakeStrength.gentle.topplesFurniture, "弱めた段で物が倒れてくる")
        #expect(!ShakeStrength.none.topplesFurniture)
    }

    @Test func 家具が倒れる段では揺れも全開() {
        // 揺れていないのに棚だけ倒れる、という見え方にはしない。
        for strength in ShakeStrength.allCases where strength.topplesFurniture {
            #expect(strength.intensity == 1)
        }
    }

    @Test func 段は選べるだけの数がある() {
        // 「揺らさない」だけでは弱めたい人の逃げ場が無い。
        #expect(ShakeStrength.allCases.count >= 3)
    }
}
