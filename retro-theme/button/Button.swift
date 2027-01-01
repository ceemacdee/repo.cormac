// The Lock Screen button in a small extension of its own, so iOS doesn't have to start the four pages of icons to draw an arrow.
import AppIntents
import SwiftUI
import WidgetKit

struct LightButton: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "retro.feather") {
            ControlWidgetButton(action: SlideIntent()) { Label("Feather", systemImage: "arrow.right") }
        }.displayName("Feather").description("The iOS 6 lock screen.")
    }
}

#if TRIAL
// Other kinds of button, to see which ones iOS draws. Whatever stops this extension is kept in a file.
@main struct Buttons: WidgetBundle {
    init() {
        let file = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("said.txt")
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let to = open(file.path, O_WRONLY | O_CREAT | O_APPEND, 0o644)
        if to >= 0 { dup2(to, 2) }
        fputs("START \(getpid()) \(Date())\n", stderr)
    }
    var body: some Widget { LightButton(); Plain(); Picture(); Words(); Switch(); Opens() }
}

struct Nothing: AppIntent {
    static let title: LocalizedStringResource = "Nothing"
    func perform() async throws -> some IntentResult { .result() }
}
struct TurnOn: SetValueIntent {
    static let title: LocalizedStringResource = "Turn On"
    @Parameter(title: "On") var value: Bool
    func perform() async throws -> some IntentResult { .result() }
}
struct OpensApp: AppIntent {
    static let title: LocalizedStringResource = "Opens"
    static let openAppWhenRun = true
    func perform() async throws -> some IntentResult { .result() }
}
struct Plain: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "retro.plain") { ControlWidgetButton(action: Nothing()) { Label("Plain", systemImage: "star") } }.displayName("Plain")
    }
}
struct Picture: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "retro.picture") { ControlWidgetButton(action: Nothing()) { Image(systemName: "star") } }.displayName("Picture")
    }
}
struct Words: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "retro.words") { ControlWidgetButton(action: Nothing()) { Text("Words") } }.displayName("Words")
    }
}
struct Switch: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "retro.switch") { ControlWidgetToggle("Switch", isOn: false, action: TurnOn()) { _ in Image(systemName: "star") } }.displayName("Switch")
    }
}
struct Opens: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "retro.opens") { ControlWidgetButton(action: OpensApp()) { Label("Opens", systemImage: "star") } }.displayName("Opens")
    }
}
#else
@main struct Buttons: WidgetBundle { var body: some Widget { LightButton() } }
#endif
