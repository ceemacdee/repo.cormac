// A trial widget that fills a Home Screen page. Each square opens another app in a different way, to see on iOS 27 which ways
// open it straight from the Home Screen, with nothing of this app's own in between.
import AppIntents
import SwiftUI
import WidgetKit

@main struct Widgets: WidgetBundle { var body: some Widget { TrialWidget() } }

/// Returns the link for iOS to open.
struct ByLink: AppIntent {
    static let title: LocalizedStringResource = "Open by link"
    static let isDiscoverable = false
    static let openAppWhenRun = false
    @Parameter(title: "Link") var link: URL
    init() {}
    init(_ link: String) { self.link = URL(string: link)! }
    func perform() async throws -> some IntentResult & OpensIntent { .result(opensIntent: OpenURLIntent(link)) }
}

/// Opens the link itself, without this app.
struct ByItself: AppIntent {
    static let title: LocalizedStringResource = "Open it itself"
    static let isDiscoverable = false
    static let openAppWhenRun = false
    @Parameter(title: "Link") var link: URL
    init() {}
    init(_ link: String) { self.link = URL(string: link)! }
    @MainActor func perform() async throws -> some IntentResult { EnvironmentValues().openURL(link); return .result() }
}

/// Asks iOS for the app by its ID.
struct ByID: AppIntent {
    static let title: LocalizedStringResource = "Open by ID"
    static let isDiscoverable = false
    static let openAppWhenRun = false
    @Parameter(title: "ID") var id: String
    init() {}
    init(_ id: String) { self.id = id }
    @MainActor func perform() async throws -> some IntentResult {
        let shared = NSSelectorFromString("defaultWorkspace"), open = NSSelectorFromString("openApplicationWithBundleID:")
        if let type = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type, let space = type.perform(shared)?.takeUnretainedValue() as? NSObject, space.responds(to: open) {
            typealias Open = @convention(c) (NSObject, Selector, NSString) -> Bool
            let done = unsafeBitCast(space.method(for: open), to: Open.self)(space, open, id as NSString)
            NSLog("RETROWIDGET by id \(id): \(done)")
        } else { NSLog("RETROWIDGET no workspace") }
        return .result()
    }
}

/// Apple's own way: the person picks the app in Edit Widget.
struct Choice: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "iOS 6 icons"
    @Parameter(title: "First icon") var first: SystemShortcut?
    @Parameter(title: "Second icon") var second: SystemShortcut?
}

struct Moment: TimelineEntry { let date: Date, choice: Choice }

struct Source: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Moment { Moment(date: .now, choice: Choice()) }
    func snapshot(for choice: Choice, in context: Context) async -> Moment { Moment(date: .now, choice: choice) }
    func timeline(for choice: Choice, in context: Context) async -> Timeline<Moment> {
        NSLog("RETROWIDGET size \(context.displaySize) chosen \(String(describing: choice.first)) \(String(describing: choice.second))")
        return Timeline(entries: [Moment(date: .now, choice: choice)], policy: .never)
    }
}

struct TrialWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "retro.trial", intent: Choice.self, provider: Source()) { Page(moment: $0) }
            .configurationDisplayName("iOS 6").description("A page of icons").supportedFamilies([.systemExtraLargePortrait, .systemLarge]).contentMarginsDisabled()
    }
}

struct Page: View {
    let moment: Moment
    func square(_ name: String, _ colour: Color) -> some View {
        VStack(spacing: 4) { RoundedRectangle(cornerRadius: 11).fill(colour).frame(width: 60, height: 60); Text(name).font(.system(size: 11, weight: .medium)).foregroundStyle(.white) }
    }
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 24) {
            Button(intent: ByLink("maps://")) { square("WLink", .red) }
            Button(intent: ByItself("calshow://")) { square("WItself", .green) }
            Button(intent: ByID("com.apple.MobileAddressBook")) { square("WID", .blue) }
            Link(destination: URL(string: "ios6theme://control")!) { square("WOwn", .yellow) }
            if let s = moment.choice.first { Button(intent: RunSystemShortcutIntent(shortcut: s)) { square("WSystem", .purple) } } else { square("WEmpty", .gray) }
        }
        .buttonStyle(.plain).padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .containerBackground(for: .widget) { Color(red: 0.2, green: 0.25, blue: 0.3) }
    }
}
