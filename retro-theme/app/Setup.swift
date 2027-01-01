// Everything else the theme needs, in the same app: the icons, the wallpaper, and opening other apps for the icons.
import Network
import Photos
import UIKit

/// Hands the icons to Settings. iOS only takes a profile from Safari, so the app serves the one it carries to this iPhone alone.
final class IconServer {
    private var listener: NWListener?
    private let file: URL
    static let path = "/icons.mobileconfig"

    init?(file: URL?) {
        guard let file else { return nil }
        self.file = file
    }

    func start(_ ready: @escaping (URL?) -> Void) {
        if let port = listener?.port { return ready(URL(string: "http://127.0.0.1:\(port.rawValue)\(Self.path)")) }
        let setup = NWParameters.tcp
        setup.requiredInterfaceType = .loopback
        guard let listener = try? NWListener(using: setup) else { return ready(nil) }
        self.listener = listener
        listener.newConnectionHandler = { [file] line in
            line.start(queue: .main)
            line.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { data, _, _, _ in
                let request = data.flatMap { String(data: $0, encoding: .utf8) }?.split(separator: " ").prefix(2).map(String.init) ?? []
                let found = request.last == Self.path ? (try? Data(contentsOf: file)) : nil
                let head = found == nil ? "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
                    : "HTTP/1.1 200 OK\r\nContent-Type: application/x-apple-aspen-config\r\nContent-Length: \(found!.count)\r\nConnection: close\r\n\r\n"
                let body = request.first == "HEAD" ? Data() : found ?? Data()
                line.send(content: Data(head.utf8) + body, isComplete: true, completion: .contentProcessed { _ in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { line.cancel() }
                })
            }
        }
        var answered = false
        listener.stateUpdateHandler = { [weak self] state in
            guard !answered else { return }
            switch state {
            case .ready:
                answered = true
                ready(listener.port.flatMap { URL(string: "http://127.0.0.1:\($0.rawValue)\(Self.path)") })
            case .failed, .cancelled:
                answered = true
                self?.listener = nil
                ready(nil)
            default: break
            }
        }
        listener.start(queue: .main)
    }
}

enum Wallpaper {
    /// Adds the picture to Photos exactly as it is, without recompressing it.
    static func save(_ file: URL?, _ done: @escaping (Bool) -> Void) {
        guard let file else { return done(false) }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else { return DispatchQueue.main.async { done(false) } }
            PHPhotoLibrary.shared().performChanges({
                PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: file, options: nil)
            }, completionHandler: { ok, _ in DispatchQueue.main.async { done(ok) } })
        }
    }
}

/// Opens another app for an icon: `ios6theme://open?url=…&id=…&id=…&shortcut=…`. The link is tried first, then each id, as
/// several apps can share a name, and last a shortcut. Still being in front afterwards means that iOS didn't do it.
enum Opener {
    static func open(_ items: [URLQueryItem]) {
        let values = { (name: String) in items.filter { $0.name == name }.compactMap(\.value) }

        func byShortcut() {
            guard let name = values("shortcut").first?.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
                  let url = URL(string: "shortcuts://run-shortcut?name=\(name)") else { return }
            SelfTest.note("by shortcut")
            UIApplication.shared.open(url)
        }

        func byID(again: Bool) {
            guard !values("id").isEmpty else { return byShortcut() }
            let asked = values("id").contains(where: app)
            DispatchQueue.main.asyncAfter(deadline: .now() + (asked ? 1.5 : 0.5)) {
                guard UIApplication.shared.applicationState == .active else { return }
                if again { byID(again: false) } else { byShortcut() }
            }
        }

        if let url = values("url").first.flatMap({ URL(string: $0) }) {
            UIApplication.shared.open(url) { if !$0 { byID(again: true) } }
        } else {
            byID(again: true)
        }
    }

    /// The same call the App Store's Open button ends in. It isn't a documented one, so everything here is checked first.
    static func app(_ id: String) -> Bool {
        guard let type = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type else { return false }
        let shared = NSSelectorFromString("defaultWorkspace"), open = NSSelectorFromString("openApplicationWithBundleID:")
        guard type.responds(to: shared), let space = type.perform(shared)?.takeUnretainedValue() as? NSObject, space.responds(to: open) else { return false }
        typealias Open = @convention(c) (NSObject, Selector, NSString) -> Bool
        return unsafeBitCast(space.method(for: open), to: Open.self)(space, open, id as NSString)
    }
}
