// The iPhone side of the iOS 6 lock screen and control centre. The screens themselves are web/index.html.
import ActivityKit
import AVFoundation
import AVKit
import LocalAuthentication
import LockedCameraCapture
import MediaPlayer
import SwiftUI
import UserNotifications
import WebKit
import WidgetKit

@main
struct RetroApp: App {
    @Environment(\.scenePhase) private var phase
    @ObservedObject private var arrow = Held.shared

    init() { SlideIntent.held = { Held.shared.show() } }

    var body: some Scene {
        WindowGroup {
            ZStack {
                Screen().ignoresSafeArea()
                if arrow.up { SlideScreen { await Held.shared.slid() } }
            }
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .onOpenURL { Phone.shared.opened($0) }
                .onContinueUserActivity(NSUserActivityTypeLockedCameraCapture) { _ in Phone.shared.slid() }
        }
        .onChange(of: phase) { now in
            switch now {
            case .background: arrow.hide(); Phone.shared.left()
            case .active: Trial.start(); arrow.seen = arrow.up; ControlCenter.shared.reloadAllControls(); Phone.shared.stay.start(); // iOS waits a day before it draws a button again that once took too long
                 Home.shared.start(); Phone.shared.update(); Phone.shared.goOn(); SelfTest.back(Phone.shared)
            default: break
            }
        }
    }
}

/// The slider, when the arrow on the Lock Screen opened the app itself. It covers whatever the app was showing, and doesn't wait for the page.
@MainActor final class Held: ObservableObject {
    static let shared = Held()
    @Published private(set) var up = false
    var seen = false
    private var passed = Date.distantPast

    func show() {
        guard Date().timeIntervalSince(passed) > 3 else { return } // it has only just been slid, on the locked iPhone
        up = true
        seen = UIApplication.shared.applicationState == .active
    }

    /// Only once it has been on the screen: iOS can tell the app about the arrow before it brings it to the front.
    func hide() { if seen { up = false; seen = false } }

    func pass() { passed = Date(); up = false; seen = false }

    func slid() async -> Bool {
        guard await withCheckedContinuation({ answer in Phone.shared.unlock { answer.resume(returning: $0) } }) else { return false }
        for wait in [0.35, 1.3] {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { if UIApplication.shared.applicationState == .active { Phone.shared.goHome() } }
        }
        return true
    }
}

/// `-trial live` and `-trial note` put a slider on the Lock Screen in two ways, to see what iOS does when it is swiped.
enum Trial {
    private static var done = false
    static func start() {
        guard !done, let kind = UserDefaults.standard.string(forKey: "trial") else { return }
        done = true
        if kind == "live" {
            do { let it = try Activity.request(attributes: LockSlider(), content: .init(state: .init(), staleDate: nil)); NSLog("RETROSLIDE live \(it.id)") }
            catch { NSLog("RETROSLIDE live didn't start: \(error)") }
        } else {
            let center = UNUserNotificationCenter.current(), words = UNMutableNotificationContent()
            words.title = "slide to unlock"; words.body = "iOS 6"; words.interruptionLevel = .timeSensitive
            center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
                center.add(UNNotificationRequest(identifier: "slide", content: words, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 40, repeats: false))) { NSLog("RETROSLIDE note \(ok) \(String(describing: $0))") }
            }
        }
    }
}

struct Screen: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView { Box() }
    func updateUIView(_ view: UIView, context: Context) {}
}

/// Holds the page. The page is only made once there is a window for it: a web view made before iOS has started the app
/// looks right, but the first touch on it ends the app (-[UIGestureRecognizer _delayTouchesForEvent:inPhase:]).
final class Box: UIView {
    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil, subviews.isEmpty else { return }
        backgroundColor = .black
        let phone = Phone.shared
        // Volume can only be changed through Apple's own slider, and AirPlay through Apple's own button,
        // so both sit behind the page.
        for part in [phone.volumeView, phone.routeView] as [UIView] {
            part.frame = CGRect(x: 40, y: 300, width: 200, height: 40)
            addSubview(part)
        }
        phone.web.frame = bounds
        phone.web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(phone.web)
        SelfTest.slide(in: self)
    }
}

final class Phone: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    /// Made on first use, which has to be after the app has started: see Box.
    static let shared = Phone()

    let volumeView = MPVolumeView()
    let routeView = AVRoutePickerView()
    let web: WKWebView
    let stay = StayOpen()

    private let music = MPMusicPlayerController.systemMusicPlayer
    private var volumeWatch: NSKeyValueObservation?
    private var ready = false
    private var passing = false
    private var wanted = "lock"
    private var asking: LAContext?
    private var undo: String?
    private var torchOn = false
    private var coverID: MPMediaEntityPersistentID?

    override init() {
        let setup = WKWebViewConfiguration()
        setup.allowsInlineMediaPlayback = true
        web = WKWebView(frame: .zero, configuration: setup)
        super.init()
        setup.userContentController.add(self, name: "ios")
        web.navigationDelegate = self
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        routeView.prioritizesVideoDevices = true

        load(UserDefaults.standard.bool(forKey: "isSetUp") || (SelfTest.isOn && !SelfTest.isSetup) ? "index" : "setup")

        UIDevice.current.isBatteryMonitoringEnabled = true
        stay.start()
        Home.shared.start()
        volumeWatch = AVAudioSession.sharedInstance().observe(\.outputVolume) { [weak self] _, _ in
            DispatchQueue.main.async { self?.update() }
        }
        let names: [Notification.Name] = [
            UIDevice.batteryLevelDidChangeNotification, UIDevice.batteryStateDidChangeNotification,
            UIScreen.brightnessDidChangeNotification,
            .MPMusicPlayerControllerNowPlayingItemDidChange, .MPMusicPlayerControllerPlaybackStateDidChange,
        ]
        for name in names {
            NotificationCenter.default.addObserver(self, selector: #selector(update), name: name, object: nil)
        }
        if MPMediaLibrary.authorizationStatus() == .authorized { music.beginGeneratingPlaybackNotifications() }
    }

    private func load(_ name: String) {
        ready = false
        guard let page = Bundle.main.url(forResource: name, withExtension: "html", subdirectory: "web") else { return }
        web.scrollView.isScrollEnabled = name != "index"
        web.loadFileURL(page, allowingReadAccessTo: Bundle.main.bundleURL)
    }

    // MARK: setting up

    private func setUp(_ what: String) {
        let tell = { (words: String) in self.web.evaluateJavaScript("window.setup('\(what)', '\(words)'); null") }
        switch what {
        case "ready": SelfTest.setup(self)
        case "icons": load("home")
        case "copy":
            UIPasteboard.general.string = Home.shared.forClaude
            tell("Copied")
        case "paste":
            if let words = UserDefaults.standard.string(forKey: "clipboard") { // only a test starts the app with this
                UIPasteboard.general.string = words
                let back = UIPasteboard.general.string
                return tell(Home.shared.fromClaude(words) + (back == words ? "" : ", clipboard gave \(back?.count ?? -1)"))
            }
            tell(Home.shared.fromClaude(UIPasteboard.general.string))
        case "undo": tell(Home.shared.undo() ? "Undone" : "Nothing to undo")
        case "wallpaper", "lock": Wallpaper.save(part(what + ".png")) { tell($0 ? "Saved" : "Not allowed") }
        // The lock screen itself can't ask for this: iOS would want the iPhone unlocked first.
        case "slide": AVCaptureDevice.requestAccess(for: .video) { ok in DispatchQueue.main.async { ControlCenter.shared.reloadAllControls(); tell(ok ? "Ready" : "Camera is off in Settings") } }
        case "done":
            UserDefaults.standard.set(true, forKey: "isSetUp")
            load("index")
        default: break
        }
    }

    private func part(_ name: String) -> URL? { Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "setup") }

    /// Shows the icons on the page where they are changed, and keeps what it changes.
    private func icons(_ what: String, _ text: String?) {
        switch what {
        case "set": if let new = Layout.read(text.map { Data($0.utf8) }) { Home.shared.set(new) }; return
        case "done": return load("setup")
        case "undo": _ = Home.shared.undo()
        case "reset": Home.shared.reset()
        default: break
        }
        // The page can't open the widget's own folder, so the pictures go along, once.
        let list: [Any] = [String(decoding: Home.shared.layout.data, as: UTF8.self), what == "get" ? Home.shared.pictures : [:]]
        guard let data = try? JSONSerialization.data(withJSONObject: list) else { return }
        web.evaluateJavaScript("window.layout(...\(String(decoding: data, as: UTF8.self))); null")
    }

    // MARK: what the page asks for

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let command = body["cmd"] as? String else { return }
        switch command {
        case "ready":
            ready = true
            update()
            show(wanted)
            SelfTest.run(self)
        case "unlock": unlock { self.call($0 ? "unlocked" : "denied", []) }
        case "home": goHome()
        case "open":
            if let text = body["url"] as? String, let url = URL(string: text) { UIApplication.shared.open(url) }
        case "brightness":
            if let value = body["value"] as? Double { screen?.brightness = value }
        case "volume":
            if let value = body["value"] as? Double { setVolume(Float(value)) }
        case "torch": toggleTorch()
        case "music": control(body["do"] as? String ?? "")
        case "airplay": press(in: routeView)
        case "setup": setUp(body["do"] as? String ?? "")
        case "layout": icons(body["do"] as? String ?? "", body["layout"] as? String)
        case "quit": load("setup")
        default: break
        }
    }

    func opened(_ url: URL) {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        if url.host == "open" {
            // Plain black on the way through, not a glimpse of the lock screen.
            web.isHidden = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { self.web.isHidden = false }
            return Opener.open(items ?? [])
        }
        if url.host == "slid" { return slid() }
        undo = items?.first { $0.name == "undo" }?.value
        show(url.host == "control" ? "control" : "lock")
    }

    /// Opened by the slider on the locked iPhone (slide/Extension.swift). That was the unlocking, so straight on to the Home Screen.
    func slid() {
        MainActor.assumeIsolated { Held.shared.pass() }
        passing = true
        web.isHidden = true
        if UIApplication.shared.applicationState == .active { goOn() }
    }

    func goOn() {
        guard passing else { return }
        passing = false
        SelfTest.note("slid")
        for wait in [0.1, 1] {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { if UIApplication.shared.applicationState == .active { self.goHome() } }
        }
    }

    /// The app has gone to the background. It is locked again the next time it opens.
    func left() {
        wanted = "lock"
        show("lock")
        web.isHidden = false
        stay.start()
        SelfTest.note("left")
    }

    /// iOS can shut the page down while the app waits in the background. Without this it would come back black.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        ready = false
        webView.reload()
    }

    private func show(_ place: String) {
        wanted = place
        guard ready else { return }
        call("show", [place, undo ?? ""])
        undo = nil
    }

    /// This lock guards nothing, so it only stays shut when a person was turned down or cancelled. When iOS couldn't ask
    /// at all it is asked once more, and then lets go, so nobody gets stuck here.
    func unlock(again: Bool = true, _ done: @escaping (Bool) -> Void) {
        let refused: [LAError.Code] = [.authenticationFailed, .userCancel, .userFallback, .systemCancel, .appCancel, .biometryLockout]
        let context = LAContext()
        asking = context
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock") { ok, error in
            DispatchQueue.main.async {
                let code = (error as NSError?)?.code ?? 0
                SelfTest.note("asked \(ok) \(code)")
                self.asking = nil
                let couldNot = !ok && !refused.contains { $0.rawValue == code }
                if couldNot && again {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.unlock(again: false, done) }
                } else {
                    done(ok || couldNot)
                }
            }
        }
    }

    func goHome() {
        UIControl().sendAction(#selector(URLSessionTask.suspend), to: UIApplication.shared, for: nil)
    }

    private var screen: UIScreen? { web.window?.windowScene?.screen }

    private func setVolume(_ value: Float) {
        volumeView.subviews.compactMap { $0 as? UISlider }.first?.value = value
    }

    private func toggleTorch() {
        guard let light = AVCaptureDevice.default(for: .video), light.hasTorch, (try? light.lockForConfiguration()) != nil else { return }
        torchOn = light.torchMode != .on
        light.torchMode = torchOn ? .on : .off
        light.unlockForConfiguration()
        update()
    }

    private func control(_ action: String) {
        MPMediaLibrary.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else { return }
                self.music.beginGeneratingPlaybackNotifications()
                switch action {
                case "previous": self.music.skipToPreviousItem()
                case "next": self.music.skipToNextItem()
                default: self.music.playbackState == .playing ? self.music.pause() : self.music.play()
                }
                self.update()
            }
        }
    }

    private func press(in view: UIView) {
        for part in view.subviews {
            if let button = part as? UIButton { button.sendActions(for: .touchUpInside) } else { press(in: part) }
        }
    }

    // MARK: what the page is told

    @objc func update() {
        guard ready else { return }
        let device = UIDevice.current
        var state: [String: Any] = [
            "level": device.batteryLevel,
            "charging": device.batteryState == .charging,
            "full": device.batteryState == .full,
            "brightness": screen?.brightness ?? 0.5,
            "volume": AVAudioSession.sharedInstance().outputVolume,
            "torch": torchOn,
        ]
        if MPMediaLibrary.authorizationStatus() == .authorized {
            let song = music.nowPlayingItem
            state["playing"] = music.playbackState == .playing
            state["title"] = song?.title ?? ""
            if song?.persistentID != coverID {
                coverID = song?.persistentID
                let picture = song?.artwork?.image(at: CGSize(width: 150, height: 150))?.jpegData(compressionQuality: 0.85)
                state["cover"] = picture.map { "data:image/jpeg;base64," + $0.base64EncodedString() } ?? ""
            }
        }
        call("state", [state])
    }

    func call(_ name: String, _ arguments: [Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: arguments), let text = String(data: data, encoding: .utf8) else { return }
        web.evaluateJavaScript("window.ios6.\(name)(...\(text)); null")
    }
}

/// Keeps the app running behind the real Lock Screen and the Home Screen until the iPhone restarts or the app is swiped
/// away. iOS only leaves an app running while it plays sound, so this plays silence, mixed under everything else.
final class StayOpen: NSObject {
    private var player: AVAudioPlayer? // only touched on `sound`
    /// iOS can take seconds to answer about sound. Asked from the main thread, the whole screen would wait with it.
    private let sound = DispatchQueue(label: "retro.sound", qos: .userInitiated)

    override init() {
        super.init()
        let center = NotificationCenter.default
        for name in [AVAudioSession.interruptionNotification, AVAudioSession.routeChangeNotification] {
            center.addObserver(self, selector: #selector(start), name: name, object: nil)
        }
        center.addObserver(self, selector: #selector(soundRestarted), name: AVAudioSession.mediaServicesWereResetNotification, object: nil)
    }

    @objc func start() {
        guard !UserDefaults.standard.bool(forKey: "nostay") else { return }
        sound.async {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, options: .mixWithOthers)
            try? session.setActive(true)
            if self.player == nil {
                self.player = try? AVAudioPlayer(data: Self.silence)
                self.player?.numberOfLoops = -1
            }
            if self.player?.isPlaying != true { self.player?.play() }
        }
    }

    @objc private func soundRestarted() {
        sound.async { self.player = nil }
        start()
    }

    /// Ten silent seconds as a WAV file: 8,000 samples a second, one channel, 16 bits.
    private static let silence: Data = {
        let bytes: UInt32 = 160_000
        var file = Data("RIFF".utf8)
        func add<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { file.append(contentsOf: $0) } }
        add(36 + bytes); file.append(contentsOf: "WAVEfmt ".utf8); add(UInt32(16)); add(UInt16(1)); add(UInt16(1))
        add(UInt32(8_000)); add(UInt32(16_000)); add(UInt16(2)); add(UInt16(16)); file.append(contentsOf: "data".utf8); add(bytes)
        file.append(Data(count: Int(bytes)))
        return file
    }()
}

/// `-selftest setup|slide|lock|control|unlock|stay|power|open` prints whether the page and the phone can talk to each other. Used by the build.
enum SelfTest {
    private static let place = UserDefaults.standard.string(forKey: "selftest")
    private static var hasLeft = false
    private static var beats = 0
    static var isOn: Bool { place != nil }
    static var isSetup: Bool { place == "setup" }

    /// `-selftest slide` puts the locked iPhone's screen in the app, to see it next to the page and to slide it.
    static func slide(in box: UIView) {
        guard place == "slide" else { return }
        let screen = UIHostingController(rootView: SlideScreen { await MainActor.run { Phone.shared.slid() }; return true })
        screen.view.frame = box.bounds
        box.addSubview(screen.view)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { note("{slide}") }
    }

    static func setup(_ phone: Phone) {
        guard isSetup else { return }
        note("{setup}")
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { phone.web.evaluateJavaScript("document.querySelector('[data-do=icons]').click(); null") }
    }

    static func note(_ text: String) {
        guard place != nil else { return }
        if text == "left" { hasLeft = true }
        print("SELFTEST", text)
        fflush(stdout)
    }

    static func run(_ phone: Phone) {
        guard let place else { return }
        phone.opened(URL(string: "ios6theme://\(place)")!)
        if UserDefaults.standard.bool(forKey: "charging") {
            phone.call("state", [["level": 0.64, "charging": true]])
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            let question = """
            const size = u => new Promise(r => { const i = new Image(); i.onload = () => r(i.naturalWidth); i.onerror = () => r(0); i.src = u });
            const walls = await Promise.all(['#lock', '#control'].map(s => size(getComputedStyle(document.querySelector(s)).backgroundImage.slice(5, -2))));
            return JSON.stringify({ page: location.pathname.split('/').pop(), size: [innerWidth, innerHeight], ratio: devicePixelRatio, walls,
              missing: [...document.images].filter(i => i.getAttribute('src') && !i.naturalWidth).length, control: document.querySelector('#control').classList.contains('on'),
              level: phone.level, brightness: phone.brightness, volume: phone.volume, time: document.querySelector('#time').textContent });
            """
            phone.web.callAsyncJavaScript(question, arguments: [:], in: nil, in: .page) { result in
                switch result {
                case .success(let answer): note("\(answer)")
                case .failure(let error): note("no answer: \(error)")
                }
                if place == "unlock" { phone.web.evaluateJavaScript("slide(end); busy = true; say('unlock'); null") }
                if place == "stay" || place == "power" { beat() }
                if place == "stay" { phone.web.evaluateJavaScript("say('home'); null") }
                if place == "power" { pressPower() }
                if place == "open" { 
                    note("an app that isn't there: \(Opener.app("retro.not.there"))")
                    phone.opened(URL(string: "ios6theme://open?url=retronotthere%3A%2F%2F&id=retro.not.there&id=com.apple.Preferences&shortcut=Open%20Settings")!)
                }
            }
        }
    }

    /// Counts the seconds the app is really running; the count stops if iOS puts it to sleep.
    private static func beat() {
        beats += 1
        note("beat \(beats) \(UIApplication.shared.applicationState == .background ? "behind" : "in front")")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { beat() }
    }

    private static func pressPower() {
        typealias Press = @convention(c) () -> Void
        guard let services = dlopen("/System/Library/PrivateFrameworks/GraphicsServices.framework/GraphicsServices", RTLD_NOW),
              let found = dlsym(services, "GSEventLockDevice") else { return note("no power button here") }
        unsafeBitCast(found, to: Press.self)()
    }

    /// Opened again after unlocking: it has to be locked.
    static func back(_ phone: Phone) {
        guard place != nil, hasLeft else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            phone.web.evaluateJavaScript("JSON.stringify([document.body.classList.contains('open'), busy, x, document.querySelector('#control').classList.contains('on')])") { answer, _ in
                note("back \(answer ?? "no answer")")
            }
        }
    }
}
