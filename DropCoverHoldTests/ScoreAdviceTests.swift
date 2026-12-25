import Foundation
import Testing
@testable import DropCoverHold

/// 取りこぼした行動の解説。この作品の本体なので、中身まで押さえる。
///
/// 文そのものの正しさは出典（NOTES.md）と専門家の確認に委ねるしかないが、
/// 「空のまま出荷する」「同じ文を使い回す」「長すぎて読まれない」は機械で防げる。
@Suite struct ScoreAdviceTests {
    private func text(for item: ScoreBreakdown.Item) -> String {
        String(localized: ScoreAdvice.text(for: item))
    }

    private func text(for penalty: ScoreBreakdown.Penalty) -> String {
        String(localized: ScoreAdvice.text(for: penalty))
    }

    @Test func どの項目にも解説がある() {
        for item in ScoreBreakdown.Item.allCases {
            let advice = text(for: item)
            #expect(!advice.isEmpty, "\(item) に解説が無い")
            // 文言が String Catalog から引けていないと、キーがそのまま出る。
            // ここでは「英語の文になっていること」だけを見る。
            #expect(advice.contains(" "), "\(item) の解説が文になっていない")
        }
    }

    @Test func どの減点にも解説がある() {
        for penalty in ScoreBreakdown.Penalty.allCases {
            let advice = text(for: penalty)
            #expect(!advice.isEmpty, "\(penalty) に解説が無い")
            #expect(advice.contains(" "), "\(penalty) の解説が文になっていない")
        }
    }

    @Test func 解説はどれも別の文になっている() {
        // 使い回すと、違う行動に同じ説明が付いて嘘になる。
        let all = ScoreBreakdown.Item.allCases.map { text(for: $0) }
            + ScoreBreakdown.Penalty.allCases.map { text(for: $0) }
        #expect(Set(all).count == all.count, "同じ解説が二度使われている")
    }

    @Test func 解説は一文か二文に収まっている() {
        // 読まれなければ学べない。2 分の体験の終わりに読む量として、
        // 1 項目あたり 2 文までに抑える。
        for item in ScoreBreakdown.Item.allCases {
            let advice = text(for: item)
            let sentences = advice.split(whereSeparator: { ".!?".contains($0) })
                .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            #expect(sentences.count <= 2, "\(item) の解説が \(sentences.count) 文ある")
            #expect(advice.count <= 260, "\(item) の解説が長すぎる（\(advice.count) 文字）")
        }
    }

    @Test func 解説は英語で書かれている() {
        // やり取りとコメントは日本語、プロダクトの中身だけ英語。
        let all = ScoreBreakdown.Item.allCases.map { text(for: $0) }
            + ScoreBreakdown.Penalty.allCases.map { text(for: $0) }
        for advice in all {
            let hasJapanese = advice.unicodeScalars.contains { scalar in
                (0x3040...0x30FF).contains(scalar.value)      // かな
                    || (0x4E00...0x9FFF).contains(scalar.value) // 漢字
            }
            #expect(!hasJapanese, "日本語が混ざっている: \(advice)")
        }
    }

    @Test func 解説はすべて文言カタログに載っている() {
        // `LocalizedStringResource` はキーが見つからなければ英文そのものを返すので、
        // 画面には出てしまい、気づけない。カタログに載っているかは別に確かめるしかない。
        //
        // 以前ここには「理由を示す語が入っているか」を見るテストを置いていたが、
        // 語の一覧を自分の文から拾っていたため、言い回しを変えただけで落ちた。
        // 理由があるかどうかは出典（NOTES.md）と Phase 7 の専門家確認で担保する。
        let keys = ScoreBreakdown.Item.allCases.map { String(localized: ScoreAdvice.text(for: $0)) }
            + ScoreBreakdown.Penalty.allCases.map { String(localized: ScoreAdvice.text(for: $0)) }
        for key in keys {
            let found = Bundle.main.localizedString(forKey: key, value: "__なし__", table: nil)
            #expect(found != "__なし__", "カタログに無い: \(key)")
        }
    }
}
