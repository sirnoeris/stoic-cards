import XCTest

final class StoicUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTodayShowsDailyCard() {
        let app = launch(reset: true)
        XCTAssertTrue(app.staticTexts["today.quote"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["today.citation"].exists)
        XCTAssertTrue(app.staticTexts["today.translator"].exists)
        XCTAssertTrue(app.buttons["today.practice"].exists)
    }

    func testExpandMeaning() {
        let app = launch(reset: true)
        let expand = app.buttons["today.expand"]
        XCTAssertTrue(expand.waitForExistence(timeout: 5))
        expand.tap()
        XCTAssertTrue(app.staticTexts["today.meaning"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["today.scenario"].exists)
    }

    func testPracticeAndReflectionPersistAcrossRelaunch() {
        var app = launch(reset: true)
        XCTAssertTrue(app.buttons["today.practice"].waitForExistence(timeout: 5))
        app.buttons["today.practice"].tap()
        XCTAssertTrue(app.buttons["Practice noted for today"].waitForExistence(timeout: 3))

        let field = app.textFields["today.reflection"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Kept my temper on the train.")
        app.keyboards.buttons["Return"].tap()

        app.terminate()
        app = launch(reset: false)
        XCTAssertTrue(app.buttons["Practice noted for today"].waitForExistence(timeout: 5))
        let restored = app.textFields["today.reflection"]
        XCTAssertTrue(restored.waitForExistence(timeout: 3))
        XCTAssertEqual(restored.value as? String, "Kept my temper on the train.")
    }

    func testFavoriteAppearsInSaved() {
        let app = launch(reset: true)
        XCTAssertTrue(app.buttons["today.bookmark"].waitForExistence(timeout: 5))
        app.buttons["today.bookmark"].tap()
        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["library.filter.saved"].waitForExistence(timeout: 3))
        app.buttons["library.filter.saved"].tap()
        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 3))
    }

    func testLibraryFilterAndSearch() {
        let app = launch(reset: true)
        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.buttons["library.filter.marcus"].waitForExistence(timeout: 5))
        app.buttons["library.filter.marcus"].tap()
        XCTAssertTrue(app.staticTexts["Marcus Aurelius"].waitForExistence(timeout: 3))

        app.buttons["library.filter.all"].tap()
        let search = app.textFields["library.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        search.typeText("promontory")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] %@", "promontory")).firstMatch.waitForExistence(timeout: 3))
    }

    func testSettingsAppearanceAndReminderUI() {
        let app = launch(reset: true)
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.segmentedControls["settings.appearance"].waitForExistence(timeout: 5) || app.buttons["Light"].waitForExistence(timeout: 2))
        if app.buttons["Dark"].exists {
            app.buttons["Dark"].tap()
        } else if app.segmentedControls["settings.appearance"].exists {
            app.segmentedControls["settings.appearance"].buttons["Dark"].tap()
        }
        if app.buttons["Light"].exists {
            app.buttons["Light"].tap()
        }
        let toggle = app.switches["settings.reminder.toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        XCTAssertTrue(app.segmentedControls["settings.widget.mode"].waitForExistence(timeout: 3) || app.buttons["Rotating (every 2h)"].waitForExistence(timeout: 2) || app.buttons["Daily"].exists)
        XCTAssertTrue(app.switches["settings.random.toggle"].waitForExistence(timeout: 3))
        if !(app.staticTexts["settings.credits"].exists || app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "George Long")).firstMatch.exists) {
            app.swipeUp()
            app.swipeUp()
        }
        XCTAssertTrue(app.staticTexts["settings.credits"].waitForExistence(timeout: 3) || app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "George Long")).firstMatch.waitForExistence(timeout: 2))
    }

    @discardableResult
    private func launch(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        if reset {
            app.launchArguments.append("-resetStore")
        }
        app.launch()
        return app
    }
}
