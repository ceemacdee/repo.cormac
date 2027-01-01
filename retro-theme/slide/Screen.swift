// The lock screen of app/index.html, drawn by iOS itself: the page can't be used on a locked iPhone. Same places, sizes and
// shades, 390 points wide. ios6-slide.yml takes a picture of both.
import SwiftUI
import UIKit

struct SlideScreen: View {
    /// What is behind the wallpaper: the camera on the locked iPhone, nothing in the app.
    let behind: AnyView?
    /// Asks for Face ID. False puts the slider back.
    let unlock: () async -> Bool

    @State private var x: CGFloat = 0
    @State private var from: CGFloat?
    @State private var busy = false
    @State private var open = false
    @State private var power = Power.now
    private let end: CGFloat = 206.8
    init(behind: AnyView? = nil, unlock: @escaping () async -> Bool) { self.behind = behind; self.unlock = unlock }

    private let changes = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { all in
            ZStack(alignment: .topLeading) {
                if let behind { behind.frame(width: 390, height: 844) }
                Art.picture("wallpaper.jpg").resizable().frame(width: 390, height: 844)
                if power.plugged { battery.opacity(open ? 0 : 1) }
                top.offset(y: open ? -170 : 0)
                bottom.offset(y: 693 + (open ? 160 : 0))
            }
            .frame(width: 390, height: 844, alignment: .topLeading).clipped()
            .scaleEffect(x: all.size.width / 390, y: all.size.height / 844, anchor: .topLeading)
        }
        .ignoresSafeArea().background(.black).statusBarHidden().persistentSystemOverlays(.hidden).preferredColorScheme(.dark)
        .onReceive(changes) { _ in let now = Power.now; if now != power { power = now } }
    }

    // MARK: the grey bar with the time

    private var top: some View {
        ZStack(alignment: .topLeading) {
            bar([(0, 0, 0.6), (47, 0, 0.6), (47, 51, 0.68), (84, 45, 0.67), (105, 25, 0.64), (105.3, 0, 0.6), (164, 0, 0.6)], height: 164)
            Rectangle().fill(.black.opacity(0.8)).frame(width: 390, height: 1).offset(y: 163)
            TimelineView(.everyMinute) { now in
                ZStack(alignment: .topLeading) {
                    line(Art.time(now.date), "HelveticaNeue-Light", 73, height: 74, spacing: -0.5).shadow(color: .black.opacity(0.55), radius: 0.5, y: -1).offset(y: 50)
                    line(Art.date(now.date), "HelveticaNeue", 20, height: 24).shadow(color: .black.opacity(0.6), radius: 0, y: -1).offset(y: 128)
                }
            }
            HStack(spacing: 5) {
                Bars().fill(Art.silver).frame(width: 18, height: 10.8)
                words(Art.carrier)
                Wifi().frame(width: 15.12, height: 10.92)
            }.modifier(Lifted()).frame(height: 20).offset(x: 22, y: 17)
            HStack(spacing: 5) {
                if power.level >= 0 { words("\(Int((power.level * 100).rounded()))%"); Cell(power: power).frame(width: 24.8, height: 11.6) }
            }.modifier(Lifted()).frame(width: 370, height: 20, alignment: .trailing).offset(y: 17)
        }.frame(width: 390, height: 164, alignment: .topLeading)
    }

    private func words(_ text: String) -> some View { Text(text).font(.custom("HelveticaNeue-Bold", fixedSize: 14)).foregroundStyle(.white) }

    private func line(_ text: String, _ font: String, _ size: CGFloat, height: CGFloat, spacing: CGFloat = 0) -> some View {
        Text(text).font(.custom(font, fixedSize: size)).kerning(spacing).foregroundStyle(.white).lineLimit(1).fixedSize().frame(width: 390, height: height)
    }

    // MARK: the slider

    private var bottom: some View {
        ZStack(alignment: .topLeading) {
            bar([(0, 51, 0.68), (12, 51, 0.68), (37, 45, 0.67), (57, 25, 0.64), (57.3, 0, 0.6), (151, 0, 0.6)], height: 151)
            Rectangle().fill(.black.opacity(0.8)).frame(width: 390, height: 1)
            Rectangle().fill(Art.grey(75, 0.72)).frame(width: 390, height: 1).offset(y: 1)
            RoundedRectangle(cornerRadius: 14.6, style: .circular)
                .fill(LinearGradient(stops: [.init(color: .black.opacity(0.84), location: 0), .init(color: Art.grey(8, 0.84), location: 0.5), .init(color: Art.grey(34, 0.84), location: 1)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 14.6, style: .circular).strokeBorder(LinearGradient(stops: [.init(color: Art.grey(66, 0.9), location: 0.85), .init(color: Art.grey(92, 0.9), location: 1)], startPoint: .top, endPoint: .bottom), lineWidth: 1.2))
                .frame(width: 296, height: 62).offset(x: 24.4, y: 27)
            Say().opacity(max(0, 1 - x / 78)).frame(width: 203.6, height: 59).offset(x: 111.6, y: 28.2)
            knob.offset(x: 28 + x, y: 30.6)
            Camera().frame(width: 50, height: 74).offset(x: 330, y: 21)
        }.frame(width: 390, height: 151, alignment: .topLeading)
    }

    private var knob: some View {
        RoundedRectangle(cornerRadius: 11, style: .circular)
            .fill(LinearGradient(stops: [.init(color: Art.grey(254), location: 0), .init(color: Art.grey(221), location: 0.5), .init(color: Art.grey(204), location: 0.5), .init(color: Art.grey(162), location: 1)], startPoint: .top, endPoint: .bottom))
            .shadow(color: .black.opacity(0.75), radius: 1.25, y: 1.5)
            .overlay(Arrow().fill(.white.opacity(0.7)).offset(y: 1.22)).overlay(Arrow().fill(Art.grey(140)))
            .frame(width: 82, height: 54).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).onChanged { drag in
                guard !busy else { return }
                if from == nil { from = x }
                x = min(end, max(0, (from ?? 0) + drag.translation.width))
            }.onEnded { _ in
                guard from != nil else { return }
                from = nil
                if x > end - 3 { x = end; ask() } else { back() }
            })
            .accessibilityElement().accessibilityLabel("slide to unlock").accessibilityAddTraits(.isButton).accessibilityAction { ask() }
    }

    private func back() { withAnimation(.easeOut(duration: 0.22)) { x = 0 } }

    private func ask() {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            if await unlock() {
                withAnimation(.easeIn(duration: 0.32)) { open = true }
                // iOS can keep this screen for the next time, which has to begin locked again.
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                x = 0
                open = false
            } else { back() }
            busy = false
        }
    }

    private func bar(_ stops: [(CGFloat, Double, Double)], height: CGFloat) -> some View {
        LinearGradient(stops: stops.map { .init(color: Art.grey($0.1, $0.2), location: $0.0 / height) }, startPoint: .top, endPoint: .bottom).frame(width: 390, height: height)
    }

    // MARK: the big battery, while it charges

    private var battery: some View {
        let picture = Art.picture("battery-\(1 + Int((max(0, power.level) * 16).rounded())).png").resizable().frame(width: 322, height: 157.3)
        return ZStack(alignment: .topLeading) {
            picture
            picture.mask(LinearGradient(stops: [.init(color: .clear, location: 0.52), .init(color: .black, location: 1)], startPoint: .top, endPoint: .bottom))
                .scaleEffect(y: -1).opacity(0.42).offset(y: 157.3)
        }.offset(x: 34, y: 350)
    }
}

/// The grey words with the light running through them.
private struct Say: View {
    var body: some View {
        TimelineView(.animation) { now in
            let part = now.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.9) / 2.9
            let words = Text("slide to unlock").font(.custom("HelveticaNeue", fixedSize: 29)).kerning(-0.25).lineLimit(1).fixedSize()
            words.hidden().overlay(alignment: .leading) {
                GeometryReader { size in
                    LinearGradient(stops: [.init(color: Art.grey(93), location: 0.36), .init(color: .white, location: 0.47), .init(color: .white, location: 0.53), .init(color: Art.grey(93), location: 0.64)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 610.8).offset(x: -407.2 * (1 - part) - (203.6 - size.size.width) / 2)
                }
            }.mask(words)
        }
    }
}

// MARK: - what the iPhone says

struct Power: Equatable {
    var level: Double, charging: Bool, full: Bool
    var plugged: Bool { level >= 0 && (charging || full) }

    /// `-charging YES` shows it plugged in, for the pictures the build takes.
    static var now: Power {
        if UserDefaults.standard.bool(forKey: "charging") { return Power(level: 0.64, charging: true, full: false) }
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        return Power(level: Double(device.batteryLevel), charging: device.batteryState == .charging, full: device.batteryState == .full)
    }
}

enum Art {
    /// In the lock screen the pictures are its own; the app has them with its page.
    static func file(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "art") ?? Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "web/art")
    }
    private static var kept: [String: UIImage] = [:]
    static func picture(_ name: String) -> Image {
        if let it = kept[name] { return Image(uiImage: it) }
        guard let it = file(name).flatMap({ UIImage(contentsOfFile: $0.path) }) else { return Image(uiImage: UIImage()) }
        if kept.count > 2 { kept = kept.filter { $0.key == "wallpaper.jpg" } }
        kept[name] = it
        return Image(uiImage: it)
    }

    /// The page's own config.js: `window.ios6config = { carrier: 'Name', locale: 'en-AU' };`
    private static func setting(_ name: String) -> String? {
        guard let text = file("config.js").flatMap({ try? String(contentsOf: $0, encoding: .utf8) }), let at = text.range(of: name + ": '") else { return nil }
        return text[at.upperBound...].split(separator: "'", omittingEmptySubsequences: false).first.map(String.init)
    }
    static let carrier = setting("carrier") ?? "iPhone"
    private static let days = Date.FormatStyle(locale: Locale(identifier: setting("locale") ?? "en-AU"))

    static func time(_ date: Date) -> String {
        let now = Calendar.current.dateComponents([.hour, .minute], from: date), hour = (now.hour ?? 0) % 12
        return "\(hour == 0 ? 12 : hour):" + String(format: "%02d", now.minute ?? 0)
    }
    static func date(_ date: Date) -> String {
        date.formatted(days.weekday(.wide).day().month(.wide)).replacingOccurrences(of: ",", with: "")
    }

    static func grey(_ shade: Double, _ opacity: Double = 1) -> Color { Color(.sRGB, white: shade / 255, opacity: opacity) }
    static let silver = LinearGradient(colors: [.white, grey(220)], startPoint: .top, endPoint: .bottom)
}

// MARK: - the small pictures, as in the page

private struct Lifted: ViewModifier {
    func body(content: Content) -> some View { content.shadow(color: .black.opacity(0.65), radius: 0.75, y: 1) }
}

/// Draws in the page's own units, stretched to the size the view is given.
private func fit(_ path: Path, _ width: CGFloat, _ height: CGFloat, in rect: CGRect) -> Path {
    path.applying(CGAffineTransform(scaleX: rect.width / width, y: rect.height / height))
}

private struct Arrow: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addLines([CGPoint(x: 20, y: 16.2), CGPoint(x: 37, y: 16.2), CGPoint(x: 37, y: 10.2), CGPoint(x: 52, y: 21.7), CGPoint(x: 37, y: 33.2), CGPoint(x: 37, y: 27.2), CGPoint(x: 20, y: 27.2)])
        p.closeSubpath()
        return fit(p, 67.3, 44.3, in: rect)
    }
}

private struct Bars: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        for (i, h) in [3.2, 5, 7.2, 9.4, 12].enumerated() { p.addRoundedRect(in: CGRect(x: Double(i) * 4.1, y: 12 - h, width: 3.1, height: h), cornerSize: CGSize(width: 0.7, height: 0.7)) }
        return fit(p, 20, 12, in: rect)
    }
}

private struct Wifi: View {
    private struct Arc: Shape {
        let y: CGFloat, radius: CGFloat, half: Double, closed: Bool
        func path(in rect: CGRect) -> Path {
            var p = Path()
            if closed { p.move(to: CGPoint(x: 9, y: 12.7)) }
            p.addArc(center: CGPoint(x: 9, y: y), radius: radius, startAngle: .degrees(-90 - half), endAngle: .degrees(-90 + half), clockwise: false)
            if closed { p.closeSubpath() }
            return fit(p, 18, 13, in: rect)
        }
    }
    var body: some View {
        ZStack {
            Arc(y: 13.161, radius: 11.5, half: 44.08, closed: false).stroke(.white, lineWidth: 1.76)
            Arc(y: 13.319, radius: 7.3, half: 43.23, closed: false).stroke(.white, lineWidth: 1.76)
            Arc(y: 12.79, radius: 3.6, half: 43.98, closed: true).fill(.white)
        }
    }
}

private struct Cell: View {
    let power: Power
    var body: some View {
        Canvas { at, size in
            at.scaleBy(x: size.width / 31, y: size.height / 14.5)
            let silver = GraphicsContext.Shading.linearGradient(Gradient(colors: [.white, Art.grey(220)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: 14.5))
            let shell = Path(roundedRect: CGRect(x: 0.7, y: 0.7, width: 26.6, height: 13.1), cornerRadius: 3, style: .circular)
            at.fill(shell, with: .color(Color(.sRGB, red: 32 / 255, green: 38 / 255, blue: 46 / 255, opacity: 0.55)))
            at.stroke(shell, with: silver, lineWidth: 1.4)
            var nub = Path(); nub.move(to: CGPoint(x: 28.7, y: 4.7))
            nub.addQuadCurve(to: CGPoint(x: 31, y: 7.25), control: CGPoint(x: 31, y: 5)); nub.addQuadCurve(to: CGPoint(x: 28.7, y: 9.8), control: CGPoint(x: 31, y: 9.5)); nub.closeSubpath()
            at.fill(nub, with: silver)
            let low = power.level <= 0.2 && !power.charging
            let shades = low ? [(255.0, 141.0, 128.0), (224, 44, 28), (191, 22, 8)] : [(143, 224, 124), (63, 174, 54), (43, 146, 37)]
            let stops = zip(shades, [0, 0.45, 1]).map { Gradient.Stop(color: Color(.sRGB, red: $0.0 / 255, green: $0.1 / 255, blue: $0.2 / 255), location: $1) }
            at.fill(Path(roundedRect: CGRect(x: 2.2, y: 2.2, width: 23.6 * max(0, power.level), height: 10.1), cornerRadius: 1.3, style: .circular), with: .linearGradient(Gradient(stops: stops), startPoint: CGPoint(x: 0, y: 2.2), endPoint: CGPoint(x: 0, y: 12.3)))
            var sign = Path()
            if power.full {
                sign.move(to: CGPoint(x: 7.5, y: 7.25)); sign.addLine(to: CGPoint(x: 11.7, y: 7.25))
                sign.move(to: CGPoint(x: 11.7, y: 4.2)); sign.addLine(to: CGPoint(x: 15.3, y: 4.2))
                sign.addArc(center: CGPoint(x: 15.3, y: 7.25), radius: 3.05, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false); sign.addLine(to: CGPoint(x: 11.7, y: 10.3)); sign.closeSubpath()
                for y in [5.7, 8.8] { sign.move(to: CGPoint(x: 18.3, y: y)); sign.addLine(to: CGPoint(x: 20.9, y: y)) }
                at.fill(sign, with: .color(.white)); at.stroke(sign, with: .color(.white), lineWidth: 1.3)
            } else if power.charging {
                sign.addLines([CGPoint(x: 16.6, y: 1.9), CGPoint(x: 8.7, y: 8), CGPoint(x: 13.4, y: 8), CGPoint(x: 11.4, y: 12.7), CGPoint(x: 19.4, y: 6.5), CGPoint(x: 14.7, y: 6.5)]); sign.closeSubpath()
                at.fill(sign, with: .color(.white)); at.stroke(sign, with: .color(Color(.sRGB, red: 18 / 255, green: 58 / 255, blue: 16 / 255)), lineWidth: 0.6)
            }
        }
    }
}

private struct Camera: View {
    private struct Lines: Shape {
        let rows: [CGFloat], height: CGFloat
        func path(in rect: CGRect) -> Path { Path { p in for y in rows { p.addRect(CGRect(x: 13, y: y, width: 24, height: height)) } } }
    }
    private struct Case: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path(roundedRect: CGRect(x: 9.4, y: 30.5, width: 31.2, height: 18.5), cornerRadius: 2.6, style: .circular)
            p.addLines([CGPoint(x: 18, y: 30.5), CGPoint(x: 20.2, y: 26.9), CGPoint(x: 29.8, y: 26.9), CGPoint(x: 32, y: 30.5)]); p.closeSubpath()
            p.addEllipse(in: CGRect(x: 17.8, y: 32.3, width: 14.4, height: 14.4)); p.addEllipse(in: CGRect(x: 20.3, y: 34.8, width: 9.4, height: 9.4))
            return p
        }
    }
    var body: some View {
        ZStack {
            Lines(rows: [13, 18, 55, 60], height: 2).fill(.black.opacity(0.55))
            Lines(rows: [15, 20, 57, 62], height: 1).fill(.white.opacity(0.16))
            Case().fill(LinearGradient(stops: [.init(color: .white, location: 0.36), .init(color: Art.grey(220), location: 0.66)], startPoint: .top, endPoint: .bottom), style: FillStyle(eoFill: true)).opacity(0.86)
        }
    }
}
