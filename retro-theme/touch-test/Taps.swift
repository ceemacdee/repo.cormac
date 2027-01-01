// Touches every button on every screen, and says which one the app didn't survive.
import UIKit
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

    /// A small picture of the screen, in the log: the only way out of GitHub's machine for it.
    func photo(_ name: String) {
        let full = XCUIScreen.main.screenshot().image, size = CGSize(width: 258, height: 258 * full.size.height / full.size.width)
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.6) { _ in full.draw(in: CGRect(origin: .zero, size: size)) }
        for line in small.base64EncodedString(options: .lineLength64Characters).split(whereSeparator: \.isNewline) { print("PHOTO \(name) \(line)") }
    }

    /// Safari comes up over the app, sometimes only after a few seconds. Say yes there, then go back to the app.
    /// A Safari that was never opened before may show its welcome instead, so this tries twice, as a person would.
    func icons(_ button: XCUIElement) {
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        // Whoever draws the question: Safari itself, iOS, or one of Safari's helpers.
        let places = [safari, home] + ["com.apple.SafariViewService", "com.apple.Preferences"].map { XCUIApplication(bundleIdentifier: $0) }
        var allow = safari.buttons["Allow"].firstMatch
        var asked = false
        for attempt in 1...2 where !asked {
            if attempt == 2 { app.activate(); sleep(2); button.tap() }
            let opened = safari.wait(for: .runningForeground, timeout: 40)
            print("TAP \(opened ? "ok   " : "MISSING") Safari opens for the icons, try \(attempt)"); XCTAssert(opened, "Safari")
            for _ in 0..<12 where !asked {
                sleep(1)
                for place in places where !asked && place.state != .notRunning && place.buttons["Allow"].firstMatch.exists {
                    allow = place.buttons["Allow"].firstMatch; asked = true; print("TAP     the question is drawn by \(place)")
                }
            }
            photo("question\(attempt)")
            print("TAP \(asked ? "ok   " : "NOT YET") Safari asks to download the icons, try \(attempt)")
            if !asked {
                for line in safari.debugDescription.split(separator: "\n") where line.contains("127.0") || line.contains("http") || line.contains("Address") || line.contains("annot") || line.contains("StaticText") {
                    print("TAP     Safari: \(line.trimmingCharacters(in: .whitespaces).prefix(220))")
                }
            }
        }
        if asked { allow.tap() } else {
            // Where the button is in the photo, whether the test tool can see it or not.
            safari.coordinate(withNormalizedOffset: CGVector(dx: 0.837, dy: 0.521)).tap()
        }
        sleep(3); photo("allowed")
        let said = NSPredicate(format: "label CONTAINS[c] 'profile' AND label CONTAINS[c] 'settings'")
        let took = places.filter { $0.state != .notRunning }.contains { $0.descendants(matching: .any).matching(said).firstMatch.waitForExistence(timeout: 8) }
        print("TAP \(took ? "ok   " : "MISSING") the icons are downloaded, ready in Settings"); XCTAssert(took, "profile")
        app.activate(); sleep(2); check("back from Safari")
    }

    /// Installs the icons of clips.py the way a person does, then touches each. The film of it shows what every way looks like.
    func testWays() {
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari"), settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        app.launch(); sleep(4); answer(); XCUIDevice.shared.press(.home); sleep(2)
        print("TAP     icons: \(home.icons.allElementsBoundByIndex.map { $0.label })"); photo("home")
        if !home.icons["Link"].exists { install(safari, settings) }
        touch()
    }

    /// What the Home Screen shows, and where "Both" and "Gone" lead.
    func testLayout() {
        XCUIDevice.shared.press(.home); sleep(2); XCUIDevice.shared.press(.home); sleep(2); photo("page1"); home.swipeLeft(); sleep(2); photo("page2")
        print("TAP     icons: \(home.icons.allElementsBoundByIndex.filter { $0.isHittable }.map { $0.label })")
        for name in ["Direct", "Both", "Gone"] {
            let icon = home.icons[name].firstMatch
            guard icon.exists, icon.isHittable else { print("TAP MISSING icon \(name)"); continue }
            icon.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap(); sleep(8)
            print("TAP     \(name): question: \(home.alerts.firstMatch.exists ? home.alerts.firstMatch.label : "none")"); photo("after\(name)")
            if home.alerts.firstMatch.exists { home.alerts.buttons.firstMatch.tap(); sleep(1) }
            XCUIDevice.shared.press(.home); sleep(2); XCUIDevice.shared.press(.home); sleep(2); home.swipeLeft(); sleep(2)
        }
    }

    /// Only if iOS didn't pick up the icons that were put in place.
    func install(_ safari: XCUIApplication, _ settings: XCUIApplication) {
        var asked = false
        for _ in 1...6 where !asked {
            for name in ["Continue", "Not Now", "Done", "Close"] where safari.state == .runningForeground && safari.buttons[name].firstMatch.exists { safari.buttons[name].firstMatch.tap(); sleep(1) }
            XCUIDevice.shared.system.open(URL(string: "http://127.0.0.1:8123/clips.mobileconfig")!)
            asked = safari.buttons["Allow"].firstMatch.waitForExistence(timeout: 20)
        }
        print("TAP \(asked ? "ok   " : "MISSING") Safari asks"); XCTAssert(asked); guard asked else { photo("safari"); return }
        safari.buttons["Allow"].firstMatch.tap(); sleep(3); photo("allowed")
        settings.launch(); sleep(3)
        let row = settings.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Profile Downloaded'")).firstMatch
        if row.waitForExistence(timeout: 8) { row.tap() } else {
            settings.staticTexts["General"].firstMatch.tap(); sleep(2); settings.swipeUp(); sleep(1)
            settings.staticTexts["VPN & Device Management"].firstMatch.tap(); sleep(2); settings.staticTexts["Ways"].firstMatch.tap()
        }
        sleep(3); photo("profile")
        for n in 1...5 {
            if settings.buttons["Done"].exists { settings.buttons["Done"].firstMatch.tap(); print("TAP ok    installed"); break }
            let all = settings.buttons.matching(identifier: "Install").allElementsBoundByIndex + home.buttons.matching(identifier: "Install").allElementsBoundByIndex
            if let last = all.last(where: { $0.isHittable }) { last.tap() } else { print("TAP     buttons: \(settings.buttons.allElementsBoundByIndex.map { $0.label })") }
            sleep(3); photo("install\(n)")
        }
    }

    func touch() {
        let opens = ["Direct": "com.apple.MobileAddressBook", "Link": "com.apple.Preferences", "LinkPlain": "com.apple.Maps", "Through": "com.apple.mobilecal"]
        for name in ["Direct", "Link", "LinkPlain", "Through"] {
            XCUIApplication(bundleIdentifier: opens[name]!).launch(); sleep(5) // opened before, as on a phone in use
            XCUIDevice.shared.press(.home); sleep(2); XCUIDevice.shared.press(.home); sleep(2)
            let icon = home.icons[name].firstMatch
            for _ in 0..<6 where !(icon.exists && icon.isHittable) { home.swipeLeft(); sleep(1) }
            guard icon.exists, icon.isHittable else { print("TAP MISSING icon \(name)"); photo("no\(name)"); continue }
            if name == "Direct" { photo("icons") }
            let spot = icon.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
            print("TOUCH \(name) \(Date().timeIntervalSince1970)"); spot.tap(); sleep(9)
            let front = ["com.apple.mobilesafari", "com.apple.webapp", "retro.theme.ios6", opens[name]!].filter { XCUIApplication(bundleIdentifier: $0).state == .runningForeground }
            let question = home.alerts.firstMatch.exists ? home.alerts.firstMatch.label : "none"
            print("TAP \(front.contains(opens[name]!) ? "ok   " : "WRONG") \(name): in front \(front), question: \(question)"); photo("after\(name)")
            if question != "none" { answer(); sleep(2) }
        }
    }

    func see(_ what: String) { print("TAP     \(what): \(home.buttons.allElementsBoundByIndex.filter { $0.isHittable }.prefix(30).map { $0.label })"); photo(what) }

    /// Puts the trial widget on the Home Screen the way a person does, then touches each of its squares.
    func testWidget() {
        app.launch(); sleep(5); answer(); XCUIDevice.shared.press(.home); sleep(2); XCUIDevice.shared.press(.home); sleep(2); home.swipeLeft(); sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5); sleep(2); see("editing")
        if home.buttons["Edit"].firstMatch.exists { home.buttons["Edit"].firstMatch.tap(); sleep(2) }
        let add = home.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] 'Add Widget' OR label == 'Add'")).firstMatch
        if add.exists { add.tap() }; sleep(4); see("gallery")
        let search = home.searchFields.firstMatch
        if search.waitForExistence(timeout: 8) { search.tap(); sleep(1); search.typeText("iOS 6"); sleep(4) }; see("found")
        let named = home.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'iOS 6' AND (elementType == 75 OR elementType == 9 OR elementType == 48)"))
        if let hit = named.allElementsBoundByIndex.last(where: { $0.isHittable && $0.frame.minY > 90 }) { hit.tap(); sleep(4) }; see("sizes")
        home.swipeLeft(); sleep(2); see("size2")
        let put = home.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Widget'")).allElementsBoundByIndex.last { $0.isHittable }
        put?.tap(); sleep(4); see("placed")
        if home.buttons["Done"].firstMatch.exists { home.buttons["Done"].firstMatch.tap() } else { XCUIDevice.shared.press(.home) }; sleep(4); see("widget")
        let opens = ["WLink": "com.apple.Maps", "WItself": "com.apple.mobilecal", "WID": "com.apple.MobileAddressBook", "WOwn": "retro.theme.ios6"]
        for name in ["WLink", "WItself", "WID", "WOwn"] {
            XCUIApplication(bundleIdentifier: opens[name]!).launch(); sleep(5); answer(); XCUIDevice.shared.press(.home); sleep(3)
            let square = home.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).firstMatch
            for _ in 0..<4 where !(square.exists && square.isHittable) { home.swipeLeft(); sleep(2) }
            guard square.exists else { print("TAP MISSING \(name)"); photo("no\(name)"); continue }
            let spot = square.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            print("TOUCH \(name) \(Date().timeIntervalSince1970)"); spot.tap(); sleep(8)
            let front = ["retro.theme.ios6", "com.apple.shortcuts", opens[name]!].filter { XCUIApplication(bundleIdentifier: $0).state == .runningForeground }
            print("TAP \(front.contains(opens[name]!) ? "ok   " : "WRONG") \(name): in front \(front)"); photo("after\(name)")
        }
        // Apple's own way, where the person picks the app.
        XCUIDevice.shared.press(.home); sleep(3)
        let any = home.descendants(matching: .any).matching(NSPredicate(format: "label == 'WEmpty'")).firstMatch
        for _ in 0..<4 where !(any.exists && any.isHittable) { home.swipeLeft(); sleep(2) }
        guard any.exists else { return }
        any.press(forDuration: 2); sleep(2); see("menu")
        home.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Edit Widget'")).firstMatch.tap(); sleep(3); see("settings1")
        let row = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'First icon'")).firstMatch
        if row.exists { row.tap(); sleep(4); see("picker"); photo("picker2") }
        for line in home.debugDescription.split(separator: "\n").filter({ $0.contains("label:") }).suffix(60) { print("TAP       \(line.trimmingCharacters(in: .whitespaces).prefix(150))") }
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
