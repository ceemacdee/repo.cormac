// Everything else the theme needs, in the same app: the wallpaper, and opening other apps for the icons.
import Photos
import UIKit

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
    static func open(_ icon: Icon) {
        open((icon.link.map { [URLQueryItem(name: "url", value: $0)] } ?? []) + (icon.apps ?? []).map { URLQueryItem(name: "id", value: $0) })
    }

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
