// Touches every button on every screen, and says which one the app didn't survive.
import XCTest

final class Taps: XCTestCase {
    let app = XCUIApplication()
    let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() { continueAfterFailure = true }

    /// Apple's own questions: say yes, as a person would.
    func answer() {
        for name in ["Allow", "Allow Full Access", "OK", "Open"] {
            for place in [home, app] where place.buttons[name].exists { place.buttons[name].firstMatch.tap(); return }
        }
    }

    func check(_ what: String) {
        sleep(2); answer(); sleep(1)
        let state = app.state
        print("TAP \(state == .notRunning ? "CRASH" : "ok   ") \(what) (\(state == .runningForeground ? "in front" : state == .notRunning ? "gone" : "behind"))")
        XCTAssertNotEqual(state, .notRunning, what)
        if state != .runningForeground { app.activate(); sleep(1) }
    }

    func tap(_ x: Double, _ y: Double, _ what: String) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x * app.frame.width / 390, dy: y * app.frame.width / 390)).tap()
        check(what)
    }

    /// Safari comes up over the app, sometimes only after a few seconds. Say yes there, then go back to the app.
    /// A Safari that was never opened before may show its welcome instead, so this tries twice, as a person would.
    func icons(_ button: XCUIElement) {
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari"), allow = safari.buttons["Allow"].firstMatch
        var asked = false
        for attempt in 1...2 where !asked {
            if attempt == 2 { app.activate(); sleep(2); button.tap() }
            let opened = safari.wait(for: .runningForeground, timeout: 40)
            print("TAP \(opened ? "ok   " : "MISSING") Safari opens for the icons, try \(attempt)"); XCTAssert(opened, "Safari")
            asked = allow.waitForExistence(timeout: 25)
            print("TAP \(asked ? "ok   " : "NOT YET") Safari asks to download the icons, try \(attempt)")
            if !asked {
                for line in safari.debugDescription.split(separator: "\n") where line.contains("127.0") || line.contains("http") || line.contains("Address") || line.contains("annot") || line.contains("StaticText") {
                    print("TAP     Safari: \(line.trimmingCharacters(in: .whitespaces).prefix(220))")
                }
            }
        }
        XCTAssert(asked, "Allow")
        if asked { allow.tap() }
        let said = NSPredicate(format: "label CONTAINS[c] 'profile' AND label CONTAINS[c] 'settings'")
        let took = [safari, home].contains { $0.descendants(matching: .any).matching(said).firstMatch.waitForExistence(timeout: 15) }
        print("TAP \(took ? "ok   " : "MISSING") the icons are downloaded, ready in Settings"); XCTAssert(took, "profile")
        app.activate(); sleep(2); check("back from Safari")
    }

    func testSetup() {
        app.launch(); sleep(4)
        for name in ["Save to Photos", "Show the iOS 6 Lock Screen", "Install the Icons", "Done"] {
            let button = app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
            guard button.waitForExistence(timeout: 8) else { print("TAP MISSING \(name)"); XCTFail(name); continue }
            button.tap()
            if name == "Install the Icons" { icons(button) } else { check(name) }
        }
        let gone = !app.webViews.buttons["Done"].exists
        print("TAP \(gone ? "ok   " : "MISSING") the lock screen replaces the setup screen")
        XCTAssert(gone, "Done")
        tap(355, 760, "lock screen: camera")
    }

    func testControl() {
        let scale = 390.0 / 853
        for part in 0..<3 {
            app.launchArguments = ["-selftest", "control", "-charging", "YES"]
            app.launch(); sleep(5)
            let all: [(String, Double, Double)] = [
                ("airplane", 171, 373), ("airdrop", 320, 373), ("wifi", 170, 523), ("cellular", 285, 486), ("airplay", 697, 359), ("previous", 508, 551),
                ("play", 612, 551), ("next", 710, 551), ("rotation", 153, 719), ("mirror", 333, 719), ("torch", 153, 1078), ("timer", 333, 1078),
                ("calculator", 514, 1078), ("photo", 694, 1078), ("alarm", 153, 1258), ("record", 333, 1258), ("focus", 244, 898), ("brightness", 513, 760), ("volume", 692, 760), ("add", 114, 83), ("power", 739, 83),
            ]
            for (n, one) in all.enumerated() where n % 3 == part { tap(one.1 * scale, one.2 * scale, "control: " + one.0) }
        }
    }

    func testSlideAndButtons() {
        app.launchArguments = ["-selftest", "lock"]
        app.launch(); sleep(5)
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 66, dy: app.frame.height - 93))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 260, dy: 0)))
        check("slide to unlock")
        XCUIDevice.shared.press(.home); check("home")
        let lock = NSSelectorFromString("pressLockButton")
        if XCUIDevice.shared.responds(to: lock) {
            XCUIDevice.shared.perform(lock); sleep(25)
            print("TAP power button: \(app.state == .notRunning ? "CRASH" : "still running") (state \(app.state.rawValue))")
            XCTAssertNotEqual(app.state, .notRunning, "power button")
            XCUIDevice.shared.perform(lock); sleep(2)
            XCUIDevice.shared.press(.home); sleep(2); check("woken with the power button")
        } else { print("TAP no power button here") }
    }
}
