// iOS only leaves a screen like this open while it shows the camera, so the camera runs behind the wallpaper, at its smallest
// size. No picture is taken or kept.
import AVFoundation
import AVKit
import SwiftUI

struct Viewfinder: UIViewRepresentable {
    func makeUIView(context: Context) -> Finder { Finder() }
    func updateUIView(_ view: Finder, context: Context) {}
    static func dismantleUIView(_ view: Finder, coordinator: ()) { view.stop() }

    final class Finder: UIView {
        private let session = AVCaptureSession()
        private let queue = DispatchQueue(label: "retro.viewfinder", qos: .userInitiated)
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        init() {
            super.init(frame: .zero)
            (layer as? AVCaptureVideoPreviewLayer)?.session = session
            addInteraction(AVCaptureEventInteraction { _ in })
            queue.async { [session] in
                guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                      let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input) else { return }
                session.beginConfiguration()
                if session.canSetSessionPreset(.low) { session.sessionPreset = .low }
                session.addInput(input)
                session.commitConfiguration()
                session.startRunning()
            }
        }
        required init?(coder: NSCoder) { nil }

        func stop() { queue.async { [session] in session.stopRunning() } }
    }
}
