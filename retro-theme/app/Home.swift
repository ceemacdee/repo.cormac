// Changing the Home Screen's icons: by hand, or with Claude by copying and pasting. The widget asks the app for them over this
// iPhone's own address, because an app signed with a free Apple ID can't count on sharing files with its widget.
import Network
import UIKit
import WidgetKit

final class Home {
    static let shared = Home()
    private var listener: NWListener?
    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("layout.json")
    private let before = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("layout-before.json")
    static let widget = Bundle.main.builtInPlugInsURL?.appendingPathComponent("RetroIcons.appex")

    private var shipped: Layout { Layout.read(Home.widget.flatMap { try? Data(contentsOf: $0.appendingPathComponent("layout.json")) }) ?? Layout(icons: []) }
    var layout: Layout { Layout.read(try? Data(contentsOf: file)) ?? shipped }

    /// Every icon's picture, for the page where they are changed.
    var pictures: [String: String] {
        Dictionary(layout.icons.compactMap { icon in
            Home.widget.flatMap { try? Data(contentsOf: $0.appendingPathComponent("icons/\(icon.id).png")) }.map { (icon.id, "data:image/png;base64," + $0.base64EncodedString()) }
        }, uniquingKeysWith: { one, _ in one })
    }

    func set(_ new: Layout) {
        guard new != layout else { return }
        try? layout.data.write(to: before, options: .atomic)
        try? new.data.write(to: file, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func reset() { set(shipped) }

    func undo() -> Bool {
        guard let old = Layout.read(try? Data(contentsOf: before)) else { return false }
        set(old)
        return true
    }

    // MARK: Claude

    var forClaude: String {
        let now = layout, bundle = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let list = now.icons.enumerated().map { "\($0 + 1). \($1.id) = \($1.name)\($1.hidden == true ? " (hidden)" : "")\($1.link == nil ? " (no link)" : "")" }.joined(separator: "\n")
        return """
        Claude, this is my iOS 6 Home Screen (iOS 6 app \(bundle), iOS \(UIDevice.current.systemVersion)). Change it the way I ask below.
        Answer with one code block I can copy and paste back into the app. It holds JSON with only the parts that change:
        {"order":["ids that go first, in order"],"hide":["id"],"show":["id"],"rename":{"id":"New name"},"link":{"id":"scheme://"},"size":60,"names":true,"open":"id"}
        24 icons fit on a page. Size is 40 to 70. "open" opens that app once, to try it.
        Size now: \(Int(now.size)). Names now: \(now.names ? "on" : "off").
        \(list)
        Last events: \(notes.suffix(12).joined(separator: " | "))

        What I want:\u{20}
        """
    }

    func fromClaude(_ text: String?) -> String {
        guard let text, !text.isEmpty else { return "Nothing copied" }
        guard let change = Layout.change(in: text) else { return "Not understood" }
        let (new, unknown) = layout.changed(change)
        let same = new == layout
        set(new)
        if let key = change.open, let i = new.find(key) { Opener.open(new.icons[i]) }
        if !unknown.isEmpty { note("not understood: \(unknown.prefix(5).joined(separator: ", "))") }
        return same ? (unknown.isEmpty && change.open != nil ? "Opened" : "No change") : "Changed"
    }

    private var notes: [String] {
        get { UserDefaults.standard.stringArray(forKey: "notes") ?? [] }
        set { UserDefaults.standard.set(Array(newValue.suffix(30)), forKey: "notes") }
    }
    func note(_ text: String) { notes.append(String(text.prefix(120))); SelfTest.note(text) }

    // MARK: answering the widget

    func start() {
        guard listener == nil else { return }
        let setup = NWParameters.tcp
        setup.requiredInterfaceType = .loopback
        setup.allowLocalEndpointReuse = true
        guard let port = NWEndpoint.Port(rawValue: Layout.port), let listener = try? NWListener(using: setup, on: port) else { return }
        self.listener = listener
        listener.newConnectionHandler = { line in
            line.start(queue: .main)
            line.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { data, _, _, _ in
                let path = data.flatMap { String(data: $0, encoding: .utf8) }?.split(separator: " ").dropFirst().first.map(String.init) ?? ""
                var body = Data()
                if path == "/layout.json" { body = self.layout.data }
                if path.hasPrefix("/note/") { self.note(path.dropFirst(6).removingPercentEncoding ?? "") }
                let head = "HTTP/1.1 \(path.hasPrefix("/note/") || !body.isEmpty ? "200 OK" : "404 Not Found")\r\nContent-Type: application/json\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
                line.send(content: Data(head.utf8) + body, isComplete: true, completion: .contentProcessed { _ in
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { line.cancel() }
                })
            }
        }
        listener.stateUpdateHandler = { [weak self] in if case .failed = $0 { self?.listener?.cancel(); self?.listener = nil } }
        listener.start(queue: .main)
    }
}
