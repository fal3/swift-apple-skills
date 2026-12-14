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
        XCTAssertTrue(document.waitForExistence(timeout: 25), app.debugDescription)
        document.tap()
        let field = app.descendants(matching: .any)["editor.text"]
        XCTAssertTrue(field.wait(for: \.isHittable, toEqual: true, timeout: 12), app.debugDescription)
        field.tap()
        return field
    }

    private func checkMedia(_ app: XCUIApplication, _ layout: String) {
        let status = app.staticTexts["fixture.playback"]
        let expected = "Paused at 3 · \(layout) · draft"
        XCTAssertTrue(status.wait(for: \.label, toEqual: expected, timeout: 15), status.debugDescription)
        print("Editor status \(status.label)")
    }

    private func checkResizing(_ expandedLayout: String) {
        let app = launch("--resize")
        let field = beginEdit(app)
        checkMedia(app, "narrow")
        let initial = field.value as? String
        var marker = ""
        for digit in 1...5 {
            // A single key triggers each geometry change. Type the next key
            // without focusing again so losing focus or the caret fails the test.
            app.typeText(String(digit))
            marker += String(digit)
            checkMedia(app, digit.isMultiple(of: 2) ? "narrow" : expandedLayout)
            let text = field.value as? String ?? ""
            XCTAssertTrue(text.contains(marker), text)
            XCTAssertEqual(text.replacingOccurrences(of: marker, with: ""), initial)
        }
    }

    func testCompactAndExpandedEditor() {
        checkResizing("two panes")
    }

    func testDuoEditor() throws {
        #if HAS_XCUI_HINGE && targetEnvironment(simulator)
        let hinge = try XCTUnwrap(XCUIDevice.shared.hinge)
        let original = hinge.angle
        defer { hinge.angle = original }
        hinge.angle = 0
        let app = launch("--duo")
        let field = beginEdit(app)
        checkMedia(app, "outer")
        var marker = ""
        for turn in 0..<2 {
            for (step, angle) in [CGFloat.pi, CGFloat.pi / 2, CGFloat.zero].enumerated() {
                hinge.angle = angle
                XCTAssertEqual(hinge.angle, angle, accuracy: 0.05)
                checkMedia(app, angle == 0 ? "outer" : "two panes")
                let digit = String(turn * 3 + step + 1)
                app.typeText(digit)
                marker += digit
                XCTAssertTrue((field.value as? String)?.contains(marker) == true)
            }
        }
        #else
        // Xcode 27.2 has no XCUIHinge. Exercise real, measured changes
        // in available editor width on the Duo simulator's outer display.
        checkResizing("outer")
        #endif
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
        let service = XCUIDevice.shared.voiceOverService
        let initiallyEnabled = service.isEnabled
        if !initiallyEnabled { try service.enable() }
        defer { if !initiallyEnabled { try? service.disable() } }
        // Opening a new screen with VoiceOver running gives it an initial
        // focus target. Enabling it on an idle screen can leave focus unset.
        let app = launch("--recovery")
        XCTAssertTrue(app.staticTexts["recovery.heading"].waitForExistence(timeout: 20))
        var heard: [String] = []
        do {
            heard.append(try service.currentSpeech().utterance)
        } catch let error as XCUIVoiceOverService.Error where error.code == .noSpeech {
            print("No initial speech. Moving to the first element.")
        }
        for _ in 0..<12 {
            if let title = heard.firstIndex(where: { $0.contains("load the document") }),
               let body = heard.lastIndex(where: { $0.contains("connection closed") }),
               title < body, heard.last?.contains("Retry") == true {
                print("VoiceOver order verified \(heard)")
                return
            }
            print("VoiceOver so far \(heard)")
            heard.append(try service.moveForward().utterance)
        }
        XCTFail("Expected heading, explanation, then Retry. Heard \(heard)")
    }
}
