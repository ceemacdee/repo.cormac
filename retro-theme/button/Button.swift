// The Lock Screen button in a small extension of its own, so iOS doesn't have to start the four pages of icons to draw an arrow.
import AppIntents
import SwiftUI
import WidgetKit

@main struct Buttons: WidgetBundle { var body: some Widget { LightButton() } }

struct LightButton: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "retro.feather") {
            ControlWidgetButton(action: SlideIntent()) { Label("Feather", systemImage: "arrow.right") }
        }.displayName("Feather").description("The iOS 6 lock screen.")
    }
}
