// The slider that stays on iOS's own Lock Screen, as a Live Activity. The app starts it, the widget draws it.
import ActivityKit
import Foundation

struct LockSlider: ActivityAttributes {
    struct ContentState: Codable, Hashable { var number = 0 }
}
