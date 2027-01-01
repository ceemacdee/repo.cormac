// The iPhone side of the iOS 6 lock screen and control centre. The screens themselves are web/index.html.
import AVFoundation
import AVKit
import LocalAuthentication
import MediaPlayer
import SwiftUI
import WebKit

@main
struct RetroApp: App {
    @Environment(\.scenePhase) private var phase
    private let phone = Phone()

    var body: some Scene {
        WindowGroup {
            Screen(phone: phone)
                .ignoresSafeArea()
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .onOpenURL { phone.opened($0) }
        }
        .onChange(of: phase) { now in
            switch now {
            case .background: phone.left()
            case .active: phone.update(); SelfTest.back(phone)
            default: break
            }
        }
    }
}

struct Screen: UIViewRepresentable {
    let phone: Phone

    func makeUIView(context: Context) -> UIView {
        let box = UIView()
        box.backgroundColor = .black
        // Volume can only be changed through Apple's own slider, and AirPlay through Apple's own button,
        // so both sit behind the page.
        for part in [phone.volumeView, phone.routeView] as [UIView] {
            part.frame = CGRect(x: 40, y: 300, width: 200, height: 40)
            box.addSubview(part)
        }
        let web = phone.web
        web.frame = box.bounds
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        box.addSubview(web)
        return box
    }

    func updateUIView(_ view: UIView, context: Context) {}
}

final class Phone: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    let volumeView = MPVolumeView()
    let routeView = AVRoutePickerView()
    let web: WKWebView

    private let music = MPMusicPlayerController.systemMusicPlayer
    private var volumeWatch: NSKeyValueObservation?
    private var ready = false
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

        if let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "web") {
            web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }

        UIDevice.current.isBatteryMonitoringEnabled = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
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

    // MARK: what the page asks for

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let command = body["cmd"] as? String else { return }
        switch command {
        case "ready":
            ready = true
            update()
            show(wanted)
            SelfTest.run(self)
        case "unlock": unlock()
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
        default: break
        }
    }

    func opened(_ url: URL) {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        undo = items?.first { $0.name == "undo" }?.value
        show(url.host == "control" ? "control" : "lock")
    }

    /// The app has gone to the background. It is locked again the next time it opens.
    func left() {
        wanted = "lock"
        show("lock")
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
    private func unlock(again: Bool = true) {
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
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.unlock(again: false) }
                } else {
                    self.call(ok || couldNot ? "unlocked" : "denied", [])
                }
            }
        }
    }

    private func goHome() {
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

/// `-selftest lock|control|unlock` prints whether the page and the phone can talk to each other. Used by the build.
enum SelfTest {
    private static let place = UserDefaults.standard.string(forKey: "selftest")
    private static var hasLeft = false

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
            }
        }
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
