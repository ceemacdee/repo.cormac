// swift frames.swift <film.mp4> <when it began> <touches.txt>: a strip of pictures of what followed each touch, printed for the log.
import AppKit
import AVFoundation

let film = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1])), began = Double(CommandLine.arguments[2])!
let maker = AVAssetImageGenerator(asset: film)
maker.requestedTimeToleranceBefore = .zero; maker.requestedTimeToleranceAfter = .zero; maker.appliesPreferredTrackTransform = true
let w = 120, h = 260, across = 12, count = 36, step = 0.11
for line in try! String(contentsOfFile: CommandLine.arguments[3], encoding: .utf8).split(separator: "\n") {
    let part = line.split(separator: " "); guard part.count == 3, let at = Double(part[2]) else { continue }
    let sheet = CGContext(data: nil, width: across * (w + 4), height: (count / across) * (h + 4), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    sheet.setFillColor(.white); sheet.fill(CGRect(x: 0, y: 0, width: sheet.width, height: sheet.height))
    for n in 0..<count {
        guard let image = try? maker.copyCGImage(at: CMTime(seconds: max(0, at - began - 0.3 + Double(n) * step), preferredTimescale: 600), actualTime: nil) else { continue }
        sheet.draw(image, in: CGRect(x: (n % across) * (w + 4), y: (count / across - 1 - n / across) * (h + 4), width: w, height: h))
    }
    let data = NSBitmapImageRep(cgImage: sheet.makeImage()!).representation(using: .jpeg, properties: [.compressionFactor: 0.55])!
    for row in data.base64EncodedString(options: .lineLength76Characters).split(whereSeparator: \.isNewline) { print("PHOTO film\(part[1]) \(row)") }
}
