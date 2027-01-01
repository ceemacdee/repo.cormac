// The iOS 6 lock screen on top of the locked iPhone. iOS starts this by itself from the button on its own Lock Screen, so the app
// doesn't have to be running, and nothing has to be opened after a restart. Sliding asks iOS to unlock, and the app then goes
// straight to the Home Screen. It gets no network, and nothing it does is kept.
import LockedCameraCapture
import SwiftUI

@main struct Slide: LockedCameraCaptureExtension {
    var body: some LockedCameraCaptureExtensionScene {
        LockedCameraCaptureUIScene { session in
            SlideScreen(behind: AnyView(Viewfinder())) {
                do {
                    try await session.openApplication(for: NSUserActivity(activityType: NSUserActivityTypeLockedCameraCapture))
                    return true
                } catch { return false } // turned down, or cancelled: the slider goes back
            }
        }
    }
}
