import XCTest

/// Drives the app on screen. Every wait is `waitForExistence` or a predicate
/// expectation; nothing sleeps.
final class IosSpmDemoUITests: XCTestCase {
    private var app: XCUIApplication!
    private let timeout: TimeInterval = 10

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = launch(resetSettings: true)
    }

    override func tearDown() {
        app = nil
        super.tearDown()
    }

    // MARK: Home

    func testHomeListsEveryScreen() {
        XCTAssertTrue(app.staticTexts["Invarn fixture: ios-spm"].waitForExistence(timeout: timeout))
        for id in ["home.catalog", "home.counter", "home.signup", "home.settings"] {
            XCTAssertTrue(element(id).waitForExistence(timeout: timeout), id)
        }
        XCTAssertEqual(element("home.settingsSummary").label, "Prices shown, regular rows")
    }

    // MARK: Catalog

    func testCatalogScrollsToTheLastItem() {
        openCatalog()
        XCTAssertEqual(element("catalog.count").label, "30 items")
        let last = element("catalog.row.26") // "Zip Ties" sorts last by name.
        var swipes = 0
        while !(last.exists && last.isHittable) && swipes < 20 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(last.isHittable, "Zip Ties never scrolled into view")
        XCTAssertTrue(last.label.contains("Zip Ties"), "label is \"\(last.label)\"")
    }

    func testSearchNarrowsTheList() {
        openCatalog()
        search("desk")
        waitForLabel(element("catalog.count"), "1 item")
        XCTAssertTrue(element("catalog.row.4").exists)
        XCTAssertFalse(element("catalog.row.1").exists)
    }

    func testSearchIgnoresAccents() {
        openCatalog()
        search("creme brulee")
        waitForLabel(element("catalog.count"), "1 item")
        XCTAssertTrue(element("catalog.row.27").label.contains("Crème Brûlée Torch"), "label is \"\(element("catalog.row.27").label)\"")
    }

    func testSearchWithNoMatchShowsEmptyState() {
        openCatalog()
        search("zzz")
        XCTAssertTrue(element("catalog.empty").waitForExistence(timeout: timeout))
        XCTAssertEqual(element("catalog.count").label, "0 items")
    }

    func testSortingByPricePutsCheapestFirst() {
        openCatalog()
        let sort = app.segmentedControls["catalog.sort"]
        XCTAssertTrue(sort.waitForExistence(timeout: timeout))
        sort.buttons["Price"].tap()
        let cheapest = element("catalog.row.1")
        let second = element("catalog.row.19")
        let third = element("catalog.row.22")
        XCTAssertTrue(third.waitForExistence(timeout: timeout))
        XCTAssertLessThan(cheapest.frame.minY, second.frame.minY)
        XCTAssertLessThan(second.frame.minY, third.frame.minY)
    }

    func testOpeningAnItemAndMarkingItFavorite() {
        openCatalog()
        let row = element("catalog.row.3")
        XCTAssertTrue(row.waitForExistence(timeout: timeout))
        row.tap()
        let name = element("detail.name")
        XCTAssertTrue(name.waitForExistence(timeout: timeout))
        XCTAssertEqual(name.label, "Cast Iron Pan")
        XCTAssertTrue(element("detail.price").label.contains("$34.50"), "label is \"\(element("detail.price").label)\"")
        XCTAssertTrue(element("detail.slug").label.contains("cast-iron-pan"), "label is \"\(element("detail.slug").label)\"")

        let favorite = app.buttons["detail.favorite"]
        XCTAssertEqual(favorite.label, "Add to favorites")
        favorite.tap()
        waitForLabel(favorite, "Remove from favorites")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(element("catalog.search").waitForExistence(timeout: timeout))
    }

    // MARK: Counter

    func testCounterStepsUndoesAndResets() {
        openScreen("home.counter")
        let value = element("counter.value")
        XCTAssertTrue(value.waitForExistence(timeout: timeout))
        XCTAssertEqual(value.label, "0")

        let plus = app.buttons["counter.increment"]
        plus.tap(); plus.tap(); plus.tap()
        waitForLabel(value, "3")

        app.segmentedControls["counter.step"].buttons["Step 5"].tap()
        plus.tap()
        waitForLabel(value, "8")

        app.buttons["counter.decrement"].tap()
        waitForLabel(value, "3")

        app.buttons["counter.undo"].tap()
        waitForLabel(value, "8")

        app.buttons["counter.reset"].tap()
        waitForLabel(value, "0")
    }

    func testCounterStopsAtItsMaximum() {
        openScreen("home.counter")
        app.segmentedControls["counter.step"].buttons["Step 10"].tap()
        let plus = app.buttons["counter.increment"]
        for _ in 0..<10 { plus.tap() }
        waitForLabel(element("counter.value"), "99")
        XCTAssertFalse(plus.isEnabled)
    }

    // MARK: Sign up

    func testSubmittingAnEmptyFormShowsEveryError() {
        openScreen("home.signup")
        let submit = app.buttons["form.submit"]
        XCTAssertTrue(submit.waitForExistence(timeout: timeout))
        submit.tap()
        for field in ["name", "email", "password", "age"] {
            XCTAssertTrue(element("form.error.\(field)").waitForExistence(timeout: timeout), field)
        }
        XCTAssertFalse(element("form.success").exists)
    }

    func testSubmittingAValidFormWelcomesTheUser() {
        openScreen("home.signup")
        fillForm(email: "ada@example.com")
        app.buttons["form.submit"].tap()
        let success = element("form.success")
        XCTAssertTrue(success.waitForExistence(timeout: timeout))
        // The success message is one element, so the greeting is read once and
        // no icon child can be matched in its place.
        let matches = app.descendants(matching: .any).matching(identifier: "form.success")
        XCTAssertEqual(matches.count, 1, "form.success is on \(matches.count) elements: \(matches.allElementsBoundByIndex.map(\.label))")
        XCTAssertEqual(success.label, "Welcome, Ada!", "form.success label is \"\(success.label)\"")
        XCTAssertFalse(element("form.error.email").exists)
    }

    func testABadEmailIsTheOnlyError() {
        openScreen("home.signup")
        fillForm(email: "ada@example")
        app.buttons["form.submit"].tap()
        XCTAssertTrue(element("form.error.email").waitForExistence(timeout: timeout))
        for field in ["name", "password", "age"] {
            XCTAssertFalse(element("form.error.\(field)").exists, field)
        }
        XCTAssertFalse(element("form.success").exists)
    }

    private func fillForm(email: String) {
        type("Ada Lovelace", into: app.textFields["form.name"])
        type(email, into: app.textFields["form.email"])
        type("Analytic4l!", into: app.secureTextFields["form.password"])
        type("36", into: app.textFields["form.age"])
    }

    // MARK: Settings

    func testHidingPricesRemovesThemFromTheCatalog() {
        openCatalog()
        XCTAssertTrue(element("catalog.row.1").label.contains("$2.49"), "label is \"\(element("catalog.row.1").label)\"")
        app.navigationBars.buttons.element(boundBy: 0).tap()

        openSettings()
        flip(app.switches["settings.showPrices"], to: "0")
        app.buttons["settings.done"].tap()
        waitForLabel(element("home.settingsSummary"), "Prices hidden, regular rows")

        openCatalog()
        XCTAssertFalse(element("catalog.row.1").label.contains("$2.49"), "label is \"\(element("catalog.row.1").label)\"")
    }

    func testSettingsSurviveARelaunch() {
        openSettings()
        flip(app.switches["settings.notifications"], to: "1")
        flip(app.switches["settings.compactRows"], to: "1")
        waitForLabel(element("settings.enabledCount"), "4 of 4 on")
        app.buttons["settings.done"].tap()

        app.terminate()
        app = launch(resetSettings: false)

        waitForLabel(element("home.settingsSummary"), "Prices shown, compact rows")
        openSettings()
        XCTAssertEqual(app.switches["settings.notifications"].value as? String, "1")
        XCTAssertEqual(app.switches["settings.compactRows"].value as? String, "1")
    }

    // MARK: Helpers

    private func launch(resetSettings: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"] + (resetSettings ? ["-reset-settings"] : [])
        app.launch()
        return app
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func openScreen(_ identifier: String) {
        let link = element(identifier)
        XCTAssertTrue(link.waitForExistence(timeout: timeout), identifier)
        link.tap()
    }

    private func openCatalog() {
        openScreen("home.catalog")
        XCTAssertTrue(element("catalog.count").waitForExistence(timeout: timeout))
    }

    private func openSettings() {
        openScreen("home.settings")
        XCTAssertTrue(app.buttons["settings.done"].waitForExistence(timeout: timeout))
    }

    private func search(_ text: String) {
        let field = app.textFields["catalog.search"]
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        type(text, into: field)
    }

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        field.tap()
        field.typeText(text)
    }

    /// Toggles a switch and waits until it reports `value`.
    private func flip(_ toggle: XCUIElement, to value: String) {
        XCTAssertTrue(toggle.waitForExistence(timeout: timeout))
        guard toggle.value as? String != value else { return }
        // The switch knob sits at the trailing edge of the row.
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        waitForValue(toggle, value)
    }

    private func waitForLabel(_ element: XCUIElement, _ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Label stayed \"\(element.label)\", wanted \"\(label)\"", file: file, line: line)
    }

    private func waitForValue(_ element: XCUIElement, _ value: String, file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Value stayed \(String(describing: element.value)), wanted \(value)", file: file, line: line)
    }
}
