// The Home Screen's icons, in order. Used by the app, which changes them, and by the widget, which shows them.
import Foundation

struct Icon: Codable, Equatable {
    var id: String, name: String
    var link: String?
    var apps: [String]?
    var hidden: Bool?
}

struct Layout: Codable, Equatable {
    var size = 60.0
    var names = true
    var icons: [Icon]

    static let perPage = 24, pages = 4, port: UInt16 = 47_606

    func page(_ number: Int) -> [Icon] { Array(icons.filter { $0.hidden != true }.dropFirst((number - 1) * Self.perPage).prefix(Self.perPage)) }

    static func read(_ data: Data?) -> Layout? { data.flatMap { try? JSONDecoder().decode(Layout.self, from: $0) } }
    var data: Data { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return (try? e.encode(self)) ?? Data() }

    /// What a pasted answer may ask for. Icons are named by id, or by the name under them.
    struct Change: Decodable {
        var size: Double?, names: Bool?
        var order: [String]?, hide: [String]?, show: [String]?
        var rename: [String: String]?, link: [String: String]?
        var open: String?
    }

    func find(_ key: String) -> Int? {
        let key = key.lowercased()
        return icons.firstIndex { $0.id.lowercased() == key } ?? icons.firstIndex { $0.name.lowercased() == key }
    }

    /// The layout after a change, and anything in the change that fits no icon.
    func changed(_ change: Change) -> (layout: Layout, unknown: [String]) {
        var new = self, unknown: [String] = []
        func each(_ keys: [String], _ body: (Int) -> Void) { for key in keys { if let i = find(key) { body(i) } else { unknown.append(key) } } }
        if let size = change.size { new.size = min(max(size, 40), 70) }
        if let names = change.names { new.names = names }
        each(change.hide ?? []) { new.icons[$0].hidden = true }
        each(change.show ?? []) { new.icons[$0].hidden = nil }
        for (key, name) in change.rename ?? [:] { each([key]) { new.icons[$0].name = String(name.prefix(30)) } }
        for (key, link) in change.link ?? [:] { each([key]) { if let s = URL(string: link)?.scheme, !["http", "https", "javascript", "data", "file"].contains(s.lowercased()) { new.icons[$0].link = link } else { unknown.append(link) } } }
        if let order = change.order {
            var first: [Int] = []
            each(order) { if !first.contains($0) { first.append($0) } }
            new.icons = first.map { new.icons[$0] } + new.icons.indices.filter { !first.contains($0) }.map { new.icons[$0] }
        }
        return (new, unknown)
    }

    /// The first { … } in an answer that is a change. Words around it, and code fences, don't matter.
    static func change(in text: String) -> Change? {
        let text = text.replacingOccurrences(of: "\u{201C}", with: "\"").replacingOccurrences(of: "\u{201D}", with: "\"")
        guard let from = text.firstIndex(of: "{"), let to = text.lastIndex(of: "}"), from < to else { return nil }
        return try? JSONDecoder().decode(Change.self, from: Data(text[from...to].utf8))
    }
}
