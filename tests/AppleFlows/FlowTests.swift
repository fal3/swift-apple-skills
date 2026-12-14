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

    private func selectFirstWord(_ app: XCUIApplication, _ field: XCUIElement) {
        XCTAssertEqual(field.value as? String, "Keep these edits while resizing.")
        app.typeKey(.upArrow, modifierFlags: .command)
        for _ in 0..<4 { app.typeKey(.rightArrow, modifierFlags: .shift) }
    }

    private func checkDraft(_ field: XCUIElement, _ marker: String) {
        XCTAssertEqual(field.value as? String, marker + " these edits while resizing.")
    }

    private func checkResizing(_ expandedLayout: String) {
        let app = launch("--resize")
        let field = beginEdit(app)
        checkMedia(app, "narrow")
        selectFirstWord(app, field)
        var marker = ""
        for digit in 1...5 {
            // A single key triggers each geometry change. Type the next key
            // without focusing again so losing focus or the caret fails the test.
            app.typeText(String(digit))
            marker += String(digit)
            checkMedia(app, digit.isMultiple(of: 2) ? "narrow" : expandedLayout)
            checkDraft(field, marker)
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
        selectFirstWord(app, field)
        var marker = ""
        for turn in 0..<2 {
            for (step, angle) in [CGFloat.pi, CGFloat.pi / 2, CGFloat.zero].enumerated() {
                hinge.angle = angle
                XCTAssertEqual(hinge.angle, angle, accuracy: 0.05)
                checkMedia(app, angle == 0 ? "outer" : "two panes")
                let digit = String(turn * 3 + step + 1)
                app.typeText(digit)
                marker += digit
                checkDraft(field, marker)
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

    func testRecoveryAccessibility() throws {
        let app = launch("--accessibility")
        let heading = app.staticTexts["recovery.heading"]
        let explanation = app.staticTexts["recovery.explanation"]
        let retry = app.buttons["recovery.retry"]
        XCTAssertTrue(heading.waitForExistence(timeout: 10))
        let identifiers = app.descendants(matching: .any).allElementsBoundByIndex
            .map(\.identifier).filter { $0.hasPrefix("recovery.") }
        XCTAssertEqual(identifiers, ["recovery.heading", "recovery.explanation", "recovery.retry"])
        XCTAssertEqual(heading.label, "Couldn’t load the document")
        XCTAssertTrue(explanation.label.hasPrefix("The connection closed"))
        XCTAssertTrue(explanation.label.hasSuffix("try again."))
        XCTAssertEqual(retry.label, "Retry")
        XCTAssertTrue(retry.isEnabled && retry.isHittable)
        XCTAssertLessThanOrEqual(heading.frame.maxY, explanation.frame.minY)
        XCTAssertLessThanOrEqual(explanation.frame.maxY, retry.frame.minY)
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .textClipped])
    }

    // Measure service availability on two standard controls, independently
    // of the example. A missing or incorrect utterance in the panel fails.
    private func probeVoiceOver(_ service: XCUIVoiceOverService) throws {
        let probe = launch("--probe")
        XCTAssertTrue(probe.staticTexts["VoiceOver probe"].waitForExistence(timeout: 20))
        var speech: String
        do {
            speech = try service.currentSpeech().utterance
        } catch let error as XCUIVoiceOverService.Error where error.code == .noSpeech {
            do {
                speech = try service.moveForward().utterance
            } catch {
                #if HOSTED_VOICEOVER_PROBE
                let failure = error as NSError
                if failure.domain == "AXVoiceOverAutomationErrorDomain", failure.code == 3 {
                    throw XCTSkip("No speech on native controls and VoiceOver navigation unavailable: \(failure)")
                }
                #endif
                throw error
            }
        }
        for _ in 0..<6 {
            if speech.contains("VoiceOver probe") || speech.contains("Next control") { return }
            speech = try service.moveForward().utterance
        }
        XCTFail("VoiceOver did not find the native controls")
    }

    func testVoiceOverReadsRecovery() throws {
        let service = XCUIDevice.shared.voiceOverService
        let initiallyEnabled = service.isEnabled
        if !initiallyEnabled { try service.enable() }
        defer { if !initiallyEnabled { XCTAssertNoThrow(try service.disable()) } }
        try probeVoiceOver(service)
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
