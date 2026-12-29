import XCTest
import UIKit

final class LiveActivityTests: XCTestCase {
    @MainActor
    func testBackgroundAndAppSwitcher() throws {
        let app = XCUIApplication()
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        func capture(_ name: String) {
            let screen = XCUIScreen.main.screenshot()
            if name == "05-Later" || name == "10-AfterSwipe" {
                let count = screen.image.cgImage.map(starterPixels) ?? 0
                print("Dratini pixels at \(name) = \(count)")
                XCTAssertGreaterThan(count, 25, "Dratini missing from the compact island at \(name)")
            }
            let attachment = XCTAttachment(screenshot: screen)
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
        guard browse.waitForExistence(timeout: 35), start.isHittable else {
            capture("Online selection failed")
            return XCTFail("Online selection should return to the player")
        }
        let selected = app.staticTexts["Bulbasaur"]
        XCTAssertTrue(selected.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.staticTexts["Bulbasaur is live"].waitForExistence(timeout: 10))
        if end.exists { end.tap() }
    }
}

/// Count the blue-violet pixels of the starter inside the black island, excluding wallpaper.
func starterPixels(_ image: CGImage) -> Int {
    let width = image.width / 2
    let height = image.height / 14
    let region = CGRect(x: (image.width - width) / 2, y: 0, width: width, height: height)
    guard let crop = image.cropping(to: region) else { return 0 }
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    bytes.withUnsafeMutableBytes { raw in
        let canvas = CGContext(data: raw.baseAddress, width: width, height: height,
                               bitsPerComponent: 8, bytesPerRow: width * 4,
                               space: CGColorSpaceCreateDeviceRGB(),
                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        canvas?.draw(crop, in: CGRect(x: 0, y: 0, width: width, height: height))
    }
    func black(_ pixel: Int) -> Bool {
        let i = pixel * 4
        return max(bytes[i], bytes[i+1], bytes[i+2]) < 15
    }
    var count = 0
    for y in 0..<height {
        let row = (y * width)..<((y + 1) * width)
        guard black(row.lowerBound + width / 2),
              let left = row.first(where: black), let right = row.last(where: black),
              right - left > width / 3 else { continue }
        for x in left..<right {
            let i = x * 4
            let r = Int(bytes[i]), g = Int(bytes[i+1]), b = Int(bytes[i+2])
            if b > 115 && b - max(r, g) > 24 && abs(r - g) < 40 { count += 1 }
        }
    }
    return count
}
