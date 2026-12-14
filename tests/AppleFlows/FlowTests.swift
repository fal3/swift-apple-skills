import XCTest

@MainActor
final class FlowTests: XCTestCase {
    private func launch(_ argument: String) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = [argument, "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    private func beginEdit(_ app: XCUIApplication) -> XCUIElement {
        let document = app.buttons["Trip notes"]
        XCTAssertTrue(document.waitForExistence(timeout: 20), app.debugDescription)
        document.tap()
        let field = app.descendants(matching: .any)["editor.text"]
        XCTAssertTrue(field.wait(for: \.isHittable, toEqual: true, timeout: 8), app.debugDescription)
        field.tap()
        field.typeText("123")
        XCTAssertTrue((field.value as? String)?.contains("123") == true)
        return field
    }

    private func checkMedia(_ app: XCUIApplication, _ mode: String, _ number: Int) {
        app.buttons["fixture.check"].tap()
        let status = app.staticTexts["fixture.playback"]
        XCTAssertTrue(status.wait(for: \.label, toEqual: "Paused at 3 · \(mode) · draft · \(number)",
                                  timeout: 5), status.debugDescription)
    }

    func testCompactAndExpandedEditor() {
        let app = launch("--resize")
        let field = beginEdit(app)
        let text = field.value as? String
        for (index, mode) in ["expanded", "compact", "expanded", "compact"].enumerated() {
            app.buttons["fixture.resize"].tap()
            checkMedia(app, mode, index + 1)
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            XCTAssertEqual(field.value as? String, text)
        }
        // Intentionally type without tapping again. A restored string with lost
        // keyboard focus or a moved insertion point should fail here.
        app.typeText("456")
        XCTAssertTrue((field.value as? String)?.contains("123456") == true)
    }

    func testDuoEditor() throws {
        let app = launch("--duo")
        let device = XCUIDevice.shared
        #if HAS_XCUI_HINGE && targetEnvironment(simulator)
        let hinge = try XCTUnwrap(device.hinge)
        let original = hinge.angle
        defer { hinge.angle = original }
        hinge.angle = 0
        #else
        let original = device.orientation
        defer { device.orientation = original }
        device.orientation = .portrait
        #endif
        let field = beginEdit(app)
        let text = field.value as? String
        let initial = app.windows.firstMatch.frame
        var changed = false
        for iteration in 0..<2 {
            #if HAS_XCUI_HINGE && targetEnvironment(simulator)
            for (step, angle) in [CGFloat.pi, CGFloat.pi / 2, CGFloat.zero].enumerated() {
                hinge.angle = angle
                checkMedia(app, "system", iteration * 3 + step + 1)
                XCTAssertEqual(field.value as? String, text)
                changed = changed || app.windows.firstMatch.frame.size != initial.size
            }
            #else
            for (step, orientation) in [UIDeviceOrientation.landscapeLeft, .portrait].enumerated() {
                device.orientation = orientation
                checkMedia(app, "system", iteration * 2 + step + 1)
                XCTAssertEqual(field.value as? String, text)
                changed = changed || app.windows.firstMatch.frame.size != initial.size
            }
            #endif
        }
        XCTAssertTrue(changed, "The app window never changed size")
        app.typeText("456")
        XCTAssertTrue((field.value as? String)?.contains("123456") == true)
    }

    func testLargeTextRetry() {
        let app = launch("--recovery")
        let heading = app.staticTexts["recovery.heading"]
        let retry = app.buttons["recovery.retry"]
        let scroll = app.scrollViews.firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 10), app.debugDescription)
        for attempt in 1...2 {
            XCTAssertTrue(retry.waitForExistence(timeout: 5))
            XCTAssertFalse(retry.isHittable, "Fixture must actually require scrolling")
            for _ in 0..<8 where !retry.isHittable {
                scroll.swipeUp()
            }
            XCTAssertTrue(retry.isHittable, app.debugDescription)
            XCTAssertGreaterThanOrEqual(retry.frame.height, 44)
            retry.tap()
            XCTAssertTrue(app.staticTexts["fixture.attempts"].wait(
                for: \.label, toEqual: "Attempts: \(attempt)", timeout: 5))
            let expected = attempt == 1 ? "Couldn’t load the document" : "Document loaded"
            XCTAssertTrue(heading.wait(for: \.label, toEqual: expected, timeout: 5))
            XCTAssertTrue(heading.wait(for: \.isHittable, toEqual: true, timeout: 5))
        }
        XCTAssertFalse(retry.exists)
    }

    func testVoiceOverReadsRecovery() throws {
        let app = launch("--recovery")
        XCTAssertTrue(app.staticTexts["recovery.heading"].waitForExistence(timeout: 10))
        let service = XCUIDevice.shared.voiceOverService
        let initiallyEnabled = service.isEnabled
        if !initiallyEnabled { try service.enable() }
        defer { if !initiallyEnabled { try? service.disable() } }
        var heard = [try service.currentSpeech().utterance]
        for _ in 0..<18 {
            if let title = heard.firstIndex(where: { $0.contains("load the document") }),
               let body = heard.lastIndex(where: { $0.contains("connection closed") }),
               title < body, heard.last?.contains("Retry") == true { return }
            heard.append(try service.moveForward().utterance)
        }
        XCTFail("Expected heading, explanation, then Retry. Heard \(heard)")
    }
}
