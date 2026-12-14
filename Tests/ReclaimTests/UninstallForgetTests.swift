import XCTest
@testable import ReclaimApp
@testable import ReclaimCore

final class UninstallForgetTests: XCTestCase {
    @MainActor func testForgetClosesApp() {
        let u = Uninstaller()
        let app = InstalledApp(path: "/Applications/Foo.app", name: "Foo", bundleID: "com.foo.bar", version: nil)
        u.rows = [.init(app: app)]
        u.current = app.path
        u.forget([app.path])
        XCTAssertNil(u.current)
        XCTAssertTrue(u.rows.isEmpty)
    }
}
