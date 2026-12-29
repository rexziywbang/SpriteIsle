import XCTest

final class LiveActivityTests: XCTestCase {
    @MainActor
    func testBackgroundAndAppSwitcher() throws {
        let app = XCUIApplication()
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        func capture(_ name: String) {
            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
            print("Sprite Isle / \(name) / app state \(app.state.rawValue)")
        }
        func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
            system.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
        }

        app.launch()
        let start = app.buttons["start-activity"]
        let end = app.buttons["end-activity"]
        guard start.waitForExistence(timeout: 12) else {
            capture("Start missing")
            print(app.debugDescription)
            return XCTFail("Cannot find Start")
        }
        start.tap()
        guard end.waitForExistence(timeout: 10) else {
            capture("Activity missing")
            print(app.debugDescription)
            return XCTFail("Could not start a Live Activity")
        }
        capture("01-Active")
        XCUIDevice.shared.press(.home)
        sleep(3)
        capture("02-Home")
        if system.buttons["Allow"].exists {
            system.buttons["Allow"].tap()
        }
        sleep(4)
        capture("03-Background")
        for sample in 1...4 {
            usleep(230_000)
            capture("04-Frame-\(sample)")
        }
        sleep(14)
        capture("05-Later")
        XCTAssertTrue(app.state == .runningBackground || app.state == .runningBackgroundSuspended)
        point(0.44, 0.036).press(forDuration: 1.1)
        sleep(1)
        capture("06-LongPress")
        print(system.debugDescription.prefix(4500))
        if system.buttons["Play sprite 147"].exists {
            system.buttons["Play sprite 147"].tap()
            sleep(1)
            capture("07-Reaction")
        }
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(end.waitForExistence(timeout: 6))
        capture("08-Resumed")

        // A real swipe in the app switcher has different semantics from simctl terminate.
        XCUIDevice.shared.press(.home)
        sleep(2)
        point(0.50, 0.999).press(forDuration: 0.08, thenDragTo: point(0.50, 0.46),
                                 withVelocity: 670, thenHoldForDuration: 0.9)
        sleep(1)
        capture("09-Switcher")
        print(system.debugDescription.prefix(3000))
        point(0.50, 0.61).press(forDuration: 0.08, thenDragTo: point(0.50, 0.04),
                                withVelocity: .fast, thenHoldForDuration: 0)
        let closed = app.wait(for: .notRunning, timeout: 6)
        XCUIDevice.shared.press(.home)
        sleep(4)
        capture("10-AfterSwipe")
        XCTAssertTrue(closed, "App switcher did not dismiss the card")
        if closed {
            app.launch()
            sleep(2)
            capture("11-Relaunch")
            if end.exists { end.tap() }
        }
        let browse = app.buttons["browse-sprites"]
        guard browse.waitForExistence(timeout: 5) else { return XCTFail("Missing library") }
        browse.tap()
        let online = app.buttons["sprite-1"]
        XCTAssertTrue(online.waitForExistence(timeout: 8))
        online.tap()
        let selected = app.staticTexts["Bulbasaur"]
        XCTAssertTrue(selected.waitForExistence(timeout: 35))
        XCTAssertTrue(browse.exists, "Selecting a remote sprite should dismiss the library.")
    }
}
