import XCTest

/// Drives the metronome like a user would and keeps screenshots of each step.
final class MetronomeFlowTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testMetronomeFlow() throws {
        let app = XCUIApplication()
        // Launch arguments override stored settings for this run only.
        app.launchArguments += [
            "-selectedTab", "metronome",
            "-metronome.bpm", "120",
            "-metronome.signature", "4/4",
            "-metronome.subdivision", "1",
        ]
        app.launch()
        snapshot(app, "1-metronome")

        let tempo = app.buttons["Edit tempo"]
        XCTAssertTrue(app.buttons["Faster"].waitForExistence(timeout: 10))
        app.buttons["Faster"].tap()
        XCTAssertEqual(tempo.value as? String, "121 BPM")

        let ok = app.buttons["OK"]

        // Keypad entry: OK applies it.
        tempo.tap()
        XCTAssertTrue(ok.waitForExistence(timeout: 2))
        dial(app, "87")
        snapshot(app, "0-tempo-keypad")
        ok.tap()
        XCTAssertTrue(waitForValue(tempo, "87 BPM"))

        // Cancel leaves it unchanged.
        tempo.tap()
        XCTAssertTrue(ok.waitForExistence(timeout: 2))
        dial(app, "200")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(waitForValue(tempo, "87 BPM"))

        // Out of range disables OK; Delete and Clear edit the entry.
        tempo.tap()
        XCTAssertTrue(ok.waitForExistence(timeout: 2))
        dial(app, "999")
        XCTAssertFalse(ok.isEnabled)
        snapshot(app, "0-tempo-keypad-invalid")
        app.buttons["Delete"].tap()
        app.buttons["Clear"].tap()
        dial(app, "121")
        XCTAssertTrue(ok.isEnabled)
        ok.tap()
        XCTAssertTrue(waitForValue(tempo, "121 BPM"))

        app.buttons["Start"].tap()
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 2))
        Thread.sleep(forTimeInterval: 1.2)
        snapshot(app, "2-playing")

        app.buttons["More time signatures"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 2))
        app.buttons["7/8"].tap()
        app.buttons["Triplets"].tap()
        snapshot(app, "3-sheet")

        app.buttons["Done"].tap()
        let more = app.buttons["More time signatures"]
        XCTAssertTrue(more.waitForExistence(timeout: 2))
        XCTAssertEqual(more.value as? String, "7/8")
        Thread.sleep(forTimeInterval: 0.8)
        snapshot(app, "4-seven-eight-playing")

        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Start"].waitForExistence(timeout: 2))

        app.tabBars.buttons["Tuner"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Tuner"].waitForExistence(timeout: 2))
    }

    @MainActor
    private func dial(_ app: XCUIApplication, _ digits: String) {
        for d in digits {
            app.buttons[String(d)].tap()
        }
    }

    @MainActor
    private func waitForValue(_ element: XCUIElement, _ value: String) -> Bool {
        let predicate = NSPredicate(format: "value == %@", value)
        return XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: 3) == .completed
    }

    @MainActor
    private func snapshot(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
