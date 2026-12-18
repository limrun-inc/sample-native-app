import XCTest

final class SpeedyCirclesUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Launches in US English, so the labels read "2.0s" whatever the
    /// simulator's region is.
    private func launchApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    func testStartScreenOffersTheTimeLimits() {
        let app = launchApp()
        let title = app.staticTexts["title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "Speedy Circles")
        for label in ["2.0s", "3.0s", "5.0s"] {
            XCTAssertTrue(app.buttons[label].exists, "Missing the \(label) option")
        }
        XCTAssertTrue(app.buttons["startButton"].isHittable)
    }

    func testScoringMissingAndRetrying() {
        let app = launchApp()

        let start = app.buttons["startButton"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        app.buttons["5.0s"].tap()
        start.tap()

        let circle = app.buttons["circle"]
        let score = app.descendants(matching: .any)["score"]
        XCTAssertTrue(circle.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["timeLeft"].exists)
        XCTAssertEqual(score.value as? String, "0")

        circle.tap()
        expectValue(of: score, toBe: "1")
        circle.tap()
        expectValue(of: score, toBe: "2")

        // Stop tapping: the game ends once the 5 second limit runs out.
        let retry = app.buttons["retryButton"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10))
        XCTAssertEqual(app.descendants(matching: .any)["finalScore"].value as? String, "2")
        XCTAssertFalse(circle.exists)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "game over"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        retry.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["5.0s"].isSelected, "The chosen time limit is kept")
    }

    private func expectValue(of element: XCUIElement, toBe value: String, file: StaticString = #filePath, line: UInt = #line) {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 3), .completed, "Expected \(value)", file: file, line: line)
    }
}
