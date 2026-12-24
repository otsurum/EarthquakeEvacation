import Foundation
import Testing
@testable import DropCoverHold

/// Phase 0 で絞ったビルド設定（iPad 横向き専用）が、実際に Info.plist へ出ているかを押さえる。
/// アプリ内ホストのテストなので `Bundle.main` はホストアプリのバンドルを指す。
@Suite struct BuildSetupTests {
    @Test func バンドル識別子が実名になっている() {
        #expect(Bundle.main.bundleIdentifier == "com.dropcoverhold.DropCoverHold")
    }

    @Test func iPadの向きは横2方向だけ() throws {
        let key = "UISupportedInterfaceOrientations~ipad"
        let orientations = try #require(Bundle.main.object(forInfoDictionaryKey: key) as? [String])
        #expect(Set(orientations) == [
            "UIInterfaceOrientationLandscapeLeft",
            "UIInterfaceOrientationLandscapeRight",
        ])
    }
}
