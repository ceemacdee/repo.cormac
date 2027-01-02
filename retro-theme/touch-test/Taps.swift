// Touches every button on every screen, and says which one the app didn't survive.
import UIKit
import XCTest

final class Taps: XCTestCase {
    let app = XCUIApplication()
    let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() { continueAfterFailure = true }

    /// Apple's own questions: say yes, as a person would.
    func answer() {
        for name in ["Allow", "Allow Full Access", "Allow Paste", "Allow While Using App", "OK", "Open"] {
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

    /// What is on the Home Screen now, from one look at it: asking each button whether it can be touched is slow, and can end the test.
    func see(_ what: String, in place: XCUIApplication? = nil) {
        let names = (place ?? home).debugDescription.split(separator: "\n").compactMap { line -> String? in
            guard let from = line.range(of: "label: '"), let kind = line.split(separator: ",").first else { return nil }
            return kind.trimmingCharacters(in: .whitespaces) + " " + line[from.upperBound...].prefix(40)
        }
        let once = Array(NSOrderedSet(array: names).prefix(90))
        for from in stride(from: 0, to: once.count, by: 15) { print("TAP     \(what): \(once[from..<min(from + 15, once.count)].map { "\($0)" })") }
        photo(what)
    }

    /// The first thing on the screen whose label is, or starts with, one of these.
    func thing(_ names: [String], _ seconds: Double = 8) -> XCUIElement? {
        let found = home.descendants(matching: .any).matching(NSPredicate(format: "label IN[c] %@ OR (label BEGINSWITH[c] %@)", names, names[0])).firstMatch
        return found.waitForExistence(timeout: seconds) ? found : nil
    }

    func press(_ thing: XCUIElement) { thing.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }

    /// Puts Page 1 on the Home Screen the way a person does.
    func addPage() -> Bool {
        app.launch(); sleep(5); answer(); XCUIDevice.shared.press(.home); sleep(2); XCUIDevice.shared.press(.home); sleep(2); home.swipeLeft(); sleep(2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5); sleep(2); photo("editing")
        if let edit = thing(["Edit"], 4) { press(edit); sleep(2) }; photo("menu")
        guard let add = thing(["Add Widget"], 5) else { see("noadd"); return false }
        press(add); sleep(4); photo("gallery")
        let hit = home.cells["iOS 6"].firstMatch // in the list of widgets, not the app's own icon behind it
        guard hit.waitForExistence(timeout: 10) else { see("notlisted"); return false }
        print("TAP ok    iOS lists the widget")
        press(hit); sleep(5); see("sizes")
        guard let put = home.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Widget'")).allElementsBoundByIndex.last else { return false }
        press(put); sleep(5); photo("placed")
        if let done = thing(["Done"], 4) { press(done) } else { XCUIDevice.shared.press(.home) }
        sleep(5); see("page")
        return thing(["TMaps"], 10) != nil
    }

    /// Touches these icons of the real widget. The film shows what a person would see.
    func icons(_ names: [(String, String)]) {
        guard addPage() else { print("TAP MISSING the page"); return XCTFail("no widget") }
        print("TAP     widget at \(home.icons.matching(NSPredicate(format: "label == 'iOS 6' AND value == 'Widget'")).firstMatch.frame), icons from \(home.buttons["TMaps"].firstMatch.frame) to \(home.buttons["Icon 23"].firstMatch.frame)")
        for (name, id) in names {
            // Opened once before, so that no first-time question of Apple's is in the picture.
            XCUIApplication(bundleIdentifier: id).launch(); sleep(5); answer(); sleep(1); answer(); XCUIDevice.shared.press(.home); sleep(3)
            let icon = home.buttons[name].firstMatch
            for _ in 1...2 where !icon.exists || icon.frame.midX > home.frame.width { home.swipeLeft(); sleep(2) }
            guard icon.exists, home.frame.contains(CGPoint(x: icon.frame.midX, y: icon.frame.midY)) else { print("TAP MISSING \(name)"); photo("no\(name)"); XCTFail(name); continue }
            print("TOUCH \(name) \(Date().timeIntervalSince1970)"); press(icon); sleep(8)
            let front = ["retro.theme.ios6", "com.apple.shortcuts", id].filter { XCUIApplication(bundleIdentifier: $0).state == .runningForeground }
            print("TAP \(front == [id] ? "ok   " : "WRONG") \(name): in front \(front)"); photo("after\(name)"); XCTAssertEqual(front, [id], name)
        }
    }
    func testLinks() { icons([("TMaps", "com.apple.Maps"), ("TFiles", "com.apple.DocumentsApp")]) }
    func testIDs() { icons([("TContacts", "com.apple.MobileAddressBook"), ("TReminders", "com.apple.reminders")]) }
    func testItself() { icons([("TCalendar", "com.apple.mobilecal"), ("TPhotos", "com.apple.mobileslideshow")]) }

    /// Makes the automation of "After You Unlock" as a person would, and says what iOS calls everything on the way: the steps in
    /// the setup screen come from this.
    func testShortcut() {
        app.launch(); sleep(5); answer()
        let cuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts"); cuts.launch(); sleep(6)
        func go(_ names: [String]) -> Bool {
            for name in names {
                for rule in ["label ==[c] %@", "label BEGINSWITH[c] %@", "label CONTAINS[c] %@"] {
                    let all = cuts.descendants(matching: .any).matching(NSPredicate(format: rule, name)).allElementsBoundByIndex.prefix(6)
                    guard let it = all.last(where: { $0.exists && $0.frame.height > 8 && cuts.frame.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }) else { continue }
                    print("TAP     touches \(it.label) at \(it.frame)"); press(it); sleep(3); return true
                }
            }
            print("TAP     none of \(names)"); return false
        }
        func find(_ words: String) {
            let field = cuts.searchFields.firstMatch
            if field.waitForExistence(timeout: 5) {
                press(field); sleep(2)
                let tip = cuts.keyboards.buttons["Continue"].firstMatch.exists ? cuts.keyboards.buttons["Continue"].firstMatch : home.buttons["Continue"].firstMatch
                if tip.exists { press(tip); sleep(1); press(field); sleep(1) } // iOS explains its keyboard the first time
                photo("typing\(words.count)"); if cuts.keyboards.firstMatch.exists { cuts.typeText(words) } else { print("TAP     no keyboard") }; sleep(3)
            } else { print("TAP     no search field") }
        }
        for _ in 1...3 where cuts.buttons["Continue"].exists || cuts.buttons["Get Started"].exists { _ = go(["Continue", "Get Started"]) }
        see("library", in: cuts)
        if cuts.buttons["Automation"].exists { _ = go(["Automation"]); see("automation", in: cuts) }
        _ = go(["New Automation", "Create Shortcut", "New Shortcut", "Add", "plus"]); see("new", in: cuts)
        _ = go(["Edit"]); see("editor", in: cuts) // behind the screen that offers to write the shortcut for you
        find("notification"); see("searched", in: cuts)
        _ = go(["When I get a notification", "When I receive a notification", "Notification"]); see("trigger", in: cuts)
        _ = go(["Choose", "App"]); see("apps", in: cuts)
        _ = go(["iOS 6"]); _ = go(["Done", "Add"]); see("chosen", in: cuts)
        _ = go(["Next", "Search Actions", "Add Action"]); find("Open App"); see("actions", in: cuts)
        _ = go(["Open App"]); see("openapp", in: cuts)
        _ = go(["App"]); see("which", in: cuts)
        _ = go(["iOS 6"]); _ = go(["Done"]); see("finished", in: cuts)
    }

    func testSetup() {
        app.launch(); sleep(4)
        for name in ["Save the Lock Screen", "Save the Home Screen", "Turn On Slide to Unlock", "Copy for Claude", "Undo the Last Change", "Done"] {
            let button = app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
            guard button.waitForExistence(timeout: 8) else { print("TAP MISSING \(name)"); XCTFail(name); continue }
            button.tap(); check(name)
        }
        let gone = !app.webViews.buttons["Done"].exists
        print("TAP \(gone ? "ok   " : "MISSING") the lock screen replaces the setup screen")
        XCTAssert(gone, "Done")
        tap(355, 760, "lock screen: camera")
    }

    func row(_ name: String) -> XCUIElement { app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch }

    /// What an answer from Claude does to the icons. Nothing on the screen is needed for this.
    func testChange() {
        let old = Layout(icons: ["a", "b", "c"].map { Icon(id: $0, name: $0.uppercased() + "pp", link: nil, apps: nil, hidden: nil) })
        let answer = "Sure!\n```json\n{\u{201C}order\u{201D}:[\"c\",\"App\"],\"hide\":[\"b\"],\"rename\":{\"a\":\"Apple\"},\"link\":{\"c\":\"maps://\",\"a\":\"http://x\"},\"size\":500,\"names\":false,\"show\":[\"zz\"]}\n```"
        let (new, unknown) = old.changed(Layout.change(in: answer)!)
        XCTAssertEqual(new.icons.map(\.id), ["c", "a", "b"]); XCTAssertEqual(new.icons.map(\.name), ["Cpp", "Apple", "Bpp"])
        XCTAssertEqual(new.icons[0].link, "maps://"); XCTAssertNil(new.icons[1].link); XCTAssertEqual(new.page(1).map(\.id), ["c", "a"])
        XCTAssertEqual(new.size, 70); XCTAssertFalse(new.names); XCTAssertEqual(unknown, ["zz", "http://x"]); XCTAssertEqual(Layout.read(new.data), new)
        XCTAssertNil(Layout.change(in: "no")); XCTAssertNil(Layout.change(in: "} {")); XCTAssertEqual(old.changed(Layout.change(in: "{}")!).0, old)
    }

    /// Renames and hides an icon by hand, then does the same through Claude's buttons.
    func testIcons() {
        app.launchArguments = ["-clipboard", "Here:\n```\n{\"rename\":{\"maps\":\"From Claude\"},\"show\":[\"calendar\"]}\n```"]
        app.launch(); sleep(4); answer()
        row("Change the Icons").tap(); sleep(3); check("the icons open"); photo("icons")
        XCTAssert(row("TMaps").exists); row("TMaps").tap(); sleep(1); photo("chosen")
        let name = app.webViews.textFields.firstMatch; name.tap(); sleep(1); name.typeText("TMaps 2"); row("Save").tap(); check("renamed")
        XCTAssert(row("TMaps 2").exists, "renamed"); row("TCalendar").tap(); sleep(1); row("Hide").tap(); check("hidden"); photo("hidden")
        row("Done").tap(); sleep(3)
        row("Copy for Claude").tap(); check("copied"); XCTAssert(row("Copy for Claude Copied").exists || row("Copy for Claude").label.contains("Copied"), "copied")
        row("Paste from Claude").tap(); check("pasted"); photo("pasted"); print("TAP     \(row("Paste from Claude").label)")
        XCTAssert(row("Paste from Claude").label.contains("Changed"), "pasted")
        row("Change the Icons").tap(); sleep(3); XCTAssert(row("From Claude").exists, "changed by Claude"); XCTAssert(row("TCalendar").exists); photo("changed")
        row("Undo").tap(); sleep(2); XCTAssert(row("TMaps 2").exists, "undone"); row("Reset").tap(); sleep(2); XCTAssert(row("TMaps").exists, "reset")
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

    /// The locked iPhone's screen, shown in the app: half a slide goes back, a whole one goes to the Home Screen.
    func testSlide() {
        app.launchArguments = ["-selftest", "slide", "-charging", "YES"]
        app.launch(); sleep(5); photo("slide")
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 66, dy: app.frame.height - 93))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 120, dy: 0))); sleep(1); photo("half")
        print("TAP half a slide: \(app.state == .runningForeground ? "ok   " : "WRONG")"); XCTAssertEqual(app.state, .runningForeground)
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 240, dy: 0))); sleep(4); photo("slid")
        let there = app.state != .runningForeground && app.state != .notRunning
        print("TAP a whole slide: \(there ? "ok   " : "WRONG") (state \(app.state.rawValue))"); XCTAssert(there)
        app.activate(); sleep(3); photo("again"); XCTAssertNotEqual(app.state, .notRunning)
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 240, dy: 0))); sleep(4); photo("second")
        print("TAP locked again, and a second slide: \(app.state != .runningForeground ? "ok   " : "WRONG")"); XCTAssertNotEqual(app.state, .runningForeground)
    }

    /// Puts the button on iOS's own Lock Screen the way a person does, then uses it.
    func testLocked() {
        app.launch(); answer(); let on = row("Turn On Slide to Unlock")
        guard on.waitForExistence(timeout: 40) else { photo("1-nothing"); return XCTFail("no setup screen") }
        on.tap(); for _ in 0..<6 { sleep(2); answer() }; photo("1-on")
        let lock = NSSelectorFromString("pressLockButton")
        XCUIDevice.shared.perform(lock); sleep(3); XCUIDevice.shared.perform(lock); sleep(3); photo("2-locked")
        // Taken in one go: asking for the buttons one by one fails when one goes away in between.
        func names(_ step: String) {
            func all(_ it: XCUIElementSnapshot) -> [XCUIElementSnapshot] { [it] + it.children.flatMap(all) }
            let buttons = (try? home.snapshot()).map(all)?.filter { $0.elementType == .button } ?? []
            print("SEEN \(step): " + buttons.prefix(45).map { "\($0.label)|\($0.identifier)@\(Int($0.frame.midX)),\(Int($0.frame.midY))" }.joined(separator: "; "))
        }
        names("locked")
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 2); sleep(3); photo("3-held"); names("held")
        func go(_ words: [String], _ step: String) {
            for place in [home, XCUIApplication(bundleIdentifier: "com.apple.PosterBoard")] {
                for word in words {
                    let it = place.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", word)).firstMatch
                    if it.waitForExistence(timeout: 4) { it.tap(); sleep(3); print("SEEN \(step): tapped \(it.exists ? it.label : word)"); photo(step); names(step); return }
                }
            }
            print("SEEN \(step): none of \(words)"); photo(step)
        }
        go(["Customize", "Customise"], "4-customize"); go(["Remove Flashlight", "Remove Torch"], "5-minus"); go(["Add Quick Action"], "6-plus")
        let gallery = [home, XCUIApplication(bundleIdentifier: "com.apple.PosterBoard")]
        func find(_ words: String, _ step: String) {
            guard let box = gallery.map({ $0.searchFields.firstMatch }).first(where: { $0.waitForExistence(timeout: 5) }) else { return print("SEEN \(step): nowhere to search") }
            box.tap(); sleep(1); box.typeText(words); sleep(20); photo(step)
        }
        find("iOS 6", "7-search"); go(["Slide to Unlock"], "8-chosen"); go(["Done"], "9-done")
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap(); sleep(3)
        arrow("first"); arrow("second")
        app.terminate(); sleep(2); arrow("app closed")
    }

    /// The same after the iPhone was switched off and on. Nothing here starts the app.
    func testRestarted() { arrow("restarted"); arrow("restarted, again") }

    /// Locks the iPhone, holds the arrow and slides. It has to end on the Home Screen.
    private func arrow(_ when: String) {
        let lock = NSSelectorFromString("pressLockButton"), step = when.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: " ", with: "-")
        let it = home.buttons.matching(NSPredicate(format: "identifier CONTAINS[c] 'orb' AND identifier CONTAINS[c] 'slide'")).firstMatch
        let slide = XCUIApplication(bundleIdentifier: "retro.theme.ios6.slide")
        func states() -> String { "app \(app.state.rawValue), lock screen extension \(slide.state.rawValue)" }
        print("SEEN \(when) before: \(states())")
        XCUIDevice.shared.perform(lock); sleep(3)
        if !(it.exists && it.isHittable) { XCUIDevice.shared.perform(lock); sleep(3) }
        photo(step + "-locked")
        guard it.waitForExistence(timeout: 10) else { print("TAP \(when), arrow: WRONG, not there"); return XCTFail("no arrow") }
        print("SEEN \(when) arrow: '\(it.label)' \(states())")
        it.press(forDuration: 1)
        let start = Date(), knob = app.buttons["slide to unlock"].firstMatch, shows = knob.waitForExistence(timeout: 30)
        print("SEEN \(when) held: slider after \(String(format: "%.1f", Date().timeIntervalSince(start))) s, \(states())"); photo(step + "-held")
        print("TAP \(when), holding the arrow: \(shows ? "ok" : "WRONG, no slider")"); XCTAssert(shows, when)
        sleep(2)
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 66, dy: home.frame.height - 93))
        from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 260, dy: 0)))
        var there = false, tries = 0
        usleep(700_000); photo(step + "-asks")
        while !there, tries < 25 { answer(); sleep(1); tries += 1; there = app.state != .runningForeground && home.icons["Safari"].exists && home.icons["Safari"].isHittable }
        photo(step + "-slid")
        print("TAP \(when), slide: \(there ? "ok" : "WRONG") (after \(tries) s, \(states()))"); XCTAssert(there, when)
    }

    /// Something on iOS's own Lock Screen that looks like the slider: does a swipe to the right open it?
    func testLive() { swiped("live") }
    func testNote() { swiped("note") }
    private func swiped(_ kind: String) {
        let lock = NSSelectorFromString("pressLockButton")
        func place() -> XCUIElement { home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'slide to unlock'")).firstMatch }
        func tree(_ step: String) {
            func all(_ it: XCUIElementSnapshot) -> [XCUIElementSnapshot] { [it] + it.children.flatMap(all) }
            let parts = (try? home.snapshot()).map(all)?.filter { !$0.label.isEmpty || !$0.identifier.isEmpty } ?? []
            print("SEEN \(kind) \(step): " + parts.prefix(60).map { "\($0.label.prefix(40))|\($0.identifier.prefix(40))@\(Int($0.frame.minX)),\(Int($0.frame.minY)),\(Int($0.frame.width))x\(Int($0.frame.height))" }.joined(separator: "; "))
        }
        for (step, seconds, speed) in [("quick", 0.0, 1800.0), ("slow", 0.1, 350.0), ("half", 0.0, 1800.0), ("tap", 0.0, 0.0)] {
            app.launchArguments = ["-trial", kind, "-isSetUp", "YES"]
            app.launch(); for _ in 0..<5 { sleep(2); answer() }
            XCUIDevice.shared.perform(lock); sleep(kind == "note" ? 40 : 4); XCUIDevice.shared.perform(lock); sleep(3); answer(); sleep(1)
            photo("\(step)-locked"); if step == "quick" { tree("locked") }
            let it = place()
            guard it.waitForExistence(timeout: 10) else { print("TAP \(kind), \(step): nothing on the Lock Screen"); continue }
            let y = it.frame.midY, edge = home.coordinate(withNormalizedOffset: .zero)
            print("SEEN \(kind) \(step) at \(it.frame), app \(app.state.rawValue)")
            if speed == 0 { edge.withOffset(CGVector(dx: 200, dy: y)).tap() }
            else { edge.withOffset(CGVector(dx: 60, dy: y)).press(forDuration: seconds, thenDragTo: edge.withOffset(CGVector(dx: step == "half" ? 200 : 370, dy: y)), withVelocity: XCUIGestureVelocity(CGFloat(speed)), thenHoldForDuration: 0) }
            usleep(400_000); photo("\(step)-after"); print("SEEN \(kind) \(step) just after: app \(app.state.rawValue)")
            sleep(3); photo("\(step)-3s"); tree("\(step) 3 s"); print("TAP \(kind), \(step): app \(app.state.rawValue), \(home.icons["Safari"].exists && home.icons["Safari"].isHittable ? "Home Screen" : "not the Home Screen")")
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
