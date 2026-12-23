import Combine
import XCTest
@testable import IosSpmDemo

final class SettingsStoreTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "SettingsStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testDefaults() {
        let store = SettingsStore(defaults: defaults)
        XCTAssertTrue(store.showPrices)
        XCTAssertFalse(store.compactRows)
        XCTAssertFalse(store.notifications)
        XCTAssertTrue(store.haptics)
    }

    func testDefaultSummary() {
        XCTAssertEqual(SettingsStore(defaults: defaults).summary, "Prices shown, regular rows")
    }

    func testSummaryFollowsChanges() {
        let store = SettingsStore(defaults: defaults)
        store.showPrices = false
        store.compactRows = true
        XCTAssertEqual(store.summary, "Prices hidden, compact rows")
    }

    func testEnabledCountByDefault() {
        XCTAssertEqual(SettingsStore(defaults: defaults).enabledCount, 2)
    }

    func testEnabledCountAllOn() {
        let store = SettingsStore(defaults: defaults)
        store.compactRows = true
        store.notifications = true
        XCTAssertEqual(store.enabledCount, 4)
    }

    func testChangesAreSaved() {
        let store = SettingsStore(defaults: defaults)
        store.showPrices = false
        store.notifications = true
        XCTAssertEqual(defaults.object(forKey: SettingsStore.Key.showPrices.rawValue) as? Bool, false)
        XCTAssertEqual(defaults.object(forKey: SettingsStore.Key.notifications.rawValue) as? Bool, true)
    }

    func testANewStoreReadsSavedValues() {
        let first = SettingsStore(defaults: defaults)
        first.compactRows = true
        first.haptics = false
        let second = SettingsStore(defaults: defaults)
        XCTAssertTrue(second.compactRows)
        XCTAssertFalse(second.haptics)
    }

    func testResetRestoresDefaults() {
        let store = SettingsStore(defaults: defaults)
        store.showPrices = false
        store.notifications = true
        store.reset()
        XCTAssertTrue(store.showPrices)
        XCTAssertFalse(store.notifications)
    }

    func testResetForgetsSavedValues() {
        let store = SettingsStore(defaults: defaults)
        store.compactRows = true
        store.reset()
        for key in SettingsStore.Key.allCases {
            XCTAssertNil(defaults.object(forKey: key.rawValue), key.rawValue)
        }
    }

    func testChangesPublish() {
        let store = SettingsStore(defaults: defaults)
        var changes = 0
        let cancellable = store.objectWillChange.sink { changes += 1 }
        store.showPrices = false
        store.haptics = false
        XCTAssertEqual(changes, 2)
        cancellable.cancel()
    }

    func testKeysAreNamespaced() {
        XCTAssertTrue(SettingsStore.Key.allCases.allSatisfy { $0.rawValue.hasPrefix("settings.") })
    }

    func testEveryKeyHasADefault() {
        XCTAssertEqual(SettingsStore.Key.allCases.filter(\.defaultValue), [.showPrices, .haptics])
    }
}
