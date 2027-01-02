// The slider on iOS's own Lock Screen. A first try, to see what iOS does when it is swiped.
import ActivityKit
import SwiftUI
import WidgetKit

struct LiveSlider: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LockSlider.self) { _ in
            LiveBar().activityBackgroundTint(.black.opacity(0.55)).widgetURL(URL(string: "ios6theme://slid"))
        } dynamicIsland: { _ in
            DynamicIsland { DynamicIslandExpandedRegion(.bottom) { LiveBar() } } compactLeading: { EmptyView() } compactTrailing: { EmptyView() } minimal: { EmptyView() }
        }
    }
}

struct LiveBar: View {
    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 11, style: .circular).fill(LinearGradient(colors: [Color(white: 0.99), Color(white: 0.64)], startPoint: .top, endPoint: .bottom))
                .frame(width: 82, height: 54).overlay(Image(systemName: "arrowshape.right.fill").font(.system(size: 26)).foregroundStyle(Color(white: 0.55)))
            Text("slide to unlock").font(.custom("HelveticaNeue", fixedSize: 29)).foregroundStyle(.white).lineLimit(1).fixedSize()
            Spacer(minLength: 0)
        }.padding(5)
    }
}
