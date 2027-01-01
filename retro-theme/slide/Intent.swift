// What the button on the Lock Screen does. The app, the button and the lock screen itself all have to have it.
import AppIntents

struct SlideIntent: CameraCaptureIntent {
    static let title: LocalizedStringResource = "Slide to Unlock"
    static let description = IntentDescription("Opens the iOS 6 lock screen.")
    @MainActor func perform() async throws -> some IntentResult { .result() }
}
