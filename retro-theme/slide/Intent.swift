// What the button on the Lock Screen does. The app, the button and the lock screen itself all have to have it.
import AppIntents

struct SlideIntent: CameraCaptureIntent {
    static let title: LocalizedStringResource = "Slide to Unlock"
    static let description = IntentDescription("Opens the iOS 6 lock screen.")
    /// Set by the app. On an iPhone that Face ID has already unlocked, iOS opens the app instead of the locked iPhone's own screen.
    @MainActor static var held: (() -> Void)?
    @MainActor func perform() async throws -> some IntentResult {
        Self.held?()
        return .result()
    }
}
