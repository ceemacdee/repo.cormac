// The Home Screen itself: four widgets, each filling a page with 24 icons over the wallpaper. Nothing needs setting up in them.
import AppIntents
import SwiftUI
import WidgetKit

@main struct Widgets: WidgetBundle {
    var body: some Widget { Page1(); Page2(); Page3(); Page4(); DateWidget() }
}

struct Page1: Widget { var body: some WidgetConfiguration { page(1) } }
struct Page2: Widget { var body: some WidgetConfiguration { page(2) } }
struct Page3: Widget { var body: some WidgetConfiguration { page(3) } }
struct Page4: Widget { var body: some WidgetConfiguration { page(4) } }

func page(_ number: Int) -> some WidgetConfiguration {
    StaticConfiguration(kind: "retro.page.\(number)", provider: Source(number: number)) { PageView(moment: $0) }
        .configurationDisplayName("Page \(number)").description("24 iOS 6 icons. Put it on a page of its own.")
        .supportedFamilies([.systemExtraLargePortrait]).contentMarginsDisabled().containerBackgroundRemovable(false)
}

/// The date under the time on iOS's own Lock Screen, as iOS 6 had it. At the top of its space, to be close to the clock.
struct DateWidget: Widget {
    struct Day: TimelineEntry { let date: Date }
    struct Days: TimelineProvider {
        func placeholder(in context: Context) -> Day { Day(date: .now) }
        func getSnapshot(in context: Context, completion: @escaping (Day) -> Void) { completion(Day(date: .now)) }
        func getTimeline(in context: Context, completion: @escaping (Timeline<Day>) -> Void) {
            let today = Calendar.current.startOfDay(for: .now)
            completion(Timeline(entries: (0..<14).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }.map { Day(date: $0) }, policy: .atEnd))
        }
    }
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "retro.date", provider: Days()) { day in
            Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide)).font(.custom("HelveticaNeue", size: 19)).lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Date").description("The date under the time, for the Lock Screen.").supportedFamilies([.accessoryRectangular]).contentMarginsDisabled()
    }
}

struct Moment: TimelineEntry { let date = Date(), layout: Layout, number: Int }

struct Source: TimelineProvider {
    let number: Int
    func placeholder(in context: Context) -> Moment { Moment(layout: Store.kept, number: number) }
    func getSnapshot(in context: Context, completion: @escaping (Moment) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Moment>) -> Void) {
        Store.fresh { completion(Timeline(entries: [Moment(layout: $0, number: number)], policy: .never)) }
    }
}

enum Store {
    private static let file = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("layout.json")
    /// What the app said last, or what came with it.
    static var kept: Layout {
        Layout.read(try? Data(contentsOf: file)) ?? Layout.read(Bundle.main.url(forResource: "layout", withExtension: "json").flatMap { try? Data(contentsOf: $0) }) ?? Layout(icons: [])
    }
    static func ask(_ path: String, _ done: @escaping (Data?) -> Void) {
        var ask = URLRequest(url: URL(string: "http://127.0.0.1:\(Layout.port)/\(path)")!, cachePolicy: .reloadIgnoringLocalCacheData)
        ask.timeoutInterval = 3
        URLSession.shared.dataTask(with: ask) { data, _, _ in done(data) }.resume()
    }
    static func fresh(_ done: @escaping (Layout) -> Void) {
        ask("layout.json") { data in
            guard let data, let layout = Layout.read(data) else { return done(kept) }
            try? data.write(to: file, options: .atomic)
            done(layout)
        }
    }
    static func picture(_ name: String) -> UIImage? { UIImage(contentsOfFile: Bundle.main.bundlePath + "/icons/\(name)") }
}

struct PageView: View {
    let moment: Moment

    var body: some View {
        let icons = moment.layout.page(moment.number)
        VStack(spacing: 0) {
            ForEach(0..<6, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<4, id: \.self) { column in
                        let place = row * 4 + column
                        Group { if place < icons.count { IconView(icon: icons[place], size: moment.layout.size, named: moment.layout.names) } else { Color.clear } }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .padding(.horizontal, 2).padding(.top, 4)
        .containerBackground(for: .widget) {
            if let wallpaper = Store.picture("wallpaper.jpg") { Image(uiImage: wallpaper).resizable().widgetAccentedRenderingMode(.fullColor) } else { Color(white: 0.25) }
        }
    }
}

struct IconView: View {
    let icon: Icon, size: Double, named: Bool

    var body: some View {
        opening {
            VStack(spacing: 3) {
                picture.frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: size * 0.175, style: .circular))
                    .shadow(color: .black.opacity(0.45), radius: 1.5, y: 1.5)
                if named {
                    Text(icon.name).font(.custom("HelveticaNeue-Bold", size: 11)).foregroundStyle(.white).lineLimit(1).truncationMode(.middle)
                        .shadow(color: .black.opacity(0.8), radius: 1, y: 1).frame(width: 82)
                }
            }
            .contentShape(Rectangle())
        }
        .accessibilityLabel(icon.name)
    }

    @ViewBuilder private var picture: some View {
        if let image = Store.picture(icon.id + ".png") { Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor) } else { Color.gray }
    }

    @ViewBuilder private func opening<Label: View>(@ViewBuilder _ label: () -> Label) -> some View {
        if let link = icon.link.flatMap({ URL(string: $0) }) { Button(intent: OpenLink(link), label: label).buttonStyle(.plain) }
        else { Button(intent: OpenApp(icon.apps ?? []), label: label).buttonStyle(.plain) }
    }
}

/// Opens an app by its link, straight from the Home Screen.
struct OpenLink: AppIntent {
    static let title: LocalizedStringResource = "Open"
    static let isDiscoverable = false
    static let openAppWhenRun = false
    @Parameter(title: "Link") var link: URL
    init() {}
    init(_ link: URL) { self.link = link }
    func perform() async throws -> some IntentResult & OpensIntent { .result(opensIntent: OpenURLIntent(link)) }
}

/// Opens an app that has no link, by its ID.
struct OpenApp: AppIntent {
    static let title: LocalizedStringResource = "Open App"
    static let isDiscoverable = false
    static let openAppWhenRun = false
    @Parameter(title: "Apps") var apps: [String]
    init() {}
    init(_ apps: [String]) { self.apps = apps }
    @MainActor func perform() async throws -> some IntentResult {
        let shared = NSSelectorFromString("defaultWorkspace"), open = NSSelectorFromString("openApplicationWithBundleID:")
        guard let type = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type, type.responds(to: shared),
              let space = type.perform(shared)?.takeUnretainedValue() as? NSObject, space.responds(to: open) else { return .result() }
        typealias Open = @convention(c) (NSObject, Selector, NSString) -> Bool
        for app in apps where unsafeBitCast(space.method(for: open), to: Open.self)(space, open, app as NSString) { return .result() }
        Store.ask("note/" + "\(apps.first ?? "no app") didn't open".addingPercentEncoding(withAllowedCharacters: .alphanumerics)!) { _ in }
        return .result()
    }
}
