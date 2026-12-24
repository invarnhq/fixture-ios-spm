import SwiftUI
import UIKit
import XCTest

/// Picture comparison without third-party libraries.
///
/// A view is rendered off screen with `ImageRenderer` at a fixed size and
/// scale, in light mode, then compared pixel by pixel with a reference PNG
/// that ships inside the test bundle (`Pictures/References/<name>.png`).
///
/// To record or re-record the references, run the tests with
/// `RECORD_PICTURES=1` in the test process environment. From the command
/// line that is:
///
///     TEST_RUNNER_RECORD_PICTURES=1 xcodebuild test ... \
///       -only-testing:IosSpmDemoTests/PictureTests
///
/// (xcodebuild hands `TEST_RUNNER_`-prefixed variables to the test process
/// without the prefix.) Recording writes into the source tree next to this
/// file and fails each test on purpose, so a recording run can never pass by
/// accident. Run again without the variable to compare.
enum PictureCheck {
    /// The picture passes when at least this share of pixels match.
    static let requiredMatch = 0.98
    /// Largest difference in any one colour channel (0...255) that still counts as a match.
    static let channelTolerance = 10
    static let scale: CGFloat = 2

    static var isRecording: Bool {
        ProcessInfo.processInfo.environment["RECORD_PICTURES"] == "1"
    }

    static let referencesDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appendingPathComponent("References", isDirectory: true)

    /// Longest time to wait for the first draw before giving up and letting the tests run.
    static let firstDrawLimit: TimeInterval = 120

    @MainActor private static var firstDrawDone = false

    /// Waits, once per test process, until off-screen drawing works.
    ///
    /// On a freshly started simulator the test process has to set up its
    /// graphics pipeline on its very first draw. That can take from a few
    /// seconds to well over half a minute on a busy machine. `ImageRenderer`
    /// only waits about 4 seconds, then hands back an empty picture, so the
    /// first picture test of a run would fail with 0% of pixels matching.
    ///
    /// This draws a small plain white square, throwing the result away, until
    /// a draw comes back with real pixels in it. If that has not happened
    /// within `firstDrawLimit` seconds it stops waiting without failing, and
    /// the real tests report whatever they see.
    @MainActor
    static func waitForFirstDraw() {
        guard !firstDrawDone else { return }
        firstDrawDone = true

        let deadline = Date().addingTimeInterval(firstDrawLimit)
        repeat {
            let renderer = ImageRenderer(content: Color.white.frame(width: 8, height: 8))
            renderer.scale = scale
            renderer.isOpaque = true
            if let image = renderer.cgImage, image.width > 0, image.height > 0,
               let bitmap = Bitmap(image), bitmap.hasVisiblePixel {
                return
            }
        } while Date() < deadline
    }
}

/// An RGBA8 copy of an image in sRGB, so two images can be compared byte for byte.
struct Bitmap {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    init?(_ image: CGImage) {
        let w = image.width
        let h = image.height
        var data = [UInt8](repeating: 0, count: w * h * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn else { return nil }
        width = w
        height = h
        bytes = data
    }

    /// True when at least one pixel is not blank. An empty draw comes back all
    /// zeros (transparent or black), so any pixel with colour and alpha counts.
    var hasVisiblePixel: Bool {
        stride(from: 0, to: bytes.count, by: 4).contains { base in
            bytes[base + 3] > 0 && (bytes[base] > 0 || bytes[base + 1] > 0 || bytes[base + 2] > 0)
        }
    }

    /// Share of pixels whose channels all differ by at most `tolerance`.
    func matchFraction(against other: Bitmap, tolerance: Int) -> Double {
        guard width == other.width, height == other.height, !bytes.isEmpty else { return 0 }
        var matching = 0
        let pixelCount = width * height
        for pixel in 0..<pixelCount {
            let base = pixel * 4
            var same = true
            for channel in 0..<4 where abs(Int(bytes[base + channel]) - Int(other.bytes[base + channel])) > tolerance {
                same = false
                break
            }
            if same { matching += 1 }
        }
        return Double(matching) / Double(pixelCount)
    }

    /// Mismatching pixels in red over a faded copy of `self`.
    func differenceImage(against other: Bitmap, tolerance: Int) -> UIImage? {
        guard width == other.width, height == other.height else { return nil }
        var out = [UInt8](repeating: 255, count: bytes.count)
        for pixel in 0..<(width * height) {
            let base = pixel * 4
            var differs = false
            for channel in 0..<4 where abs(Int(bytes[base + channel]) - Int(other.bytes[base + channel])) > tolerance {
                differs = true
            }
            if differs {
                out[base] = 255; out[base + 1] = 0; out[base + 2] = 0
            } else {
                let grey = UInt8(200 + Int(bytes[base]) * 55 / 255)
                out[base] = grey; out[base + 1] = grey; out[base + 2] = grey
            }
            out[base + 3] = 255
        }
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let provider = CGDataProvider(data: Data(out) as CFData),
              let image = CGImage(
                  width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                  space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
              ) else { return nil }
        return UIImage(cgImage: image)
    }
}

private final class PictureBundleToken {}

extension XCTestCase {
    /// Renders `view` at `size` points and compares it with the reference picture `name`.
    @MainActor
    func assertPicture<V: View>(
        of view: V,
        named name: String,
        size: CGSize,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        // The first draw of a test process can be very slow; wait for it once
        // before drawing anything that gets compared.
        PictureCheck.waitForFirstDraw()

        let framed = view
            .frame(width: size.width, height: size.height)
            .background(Color.white)
            .environment(\.colorScheme, .light)
            .environment(\.dynamicTypeSize, .large)
            .environment(\.layoutDirection, .leftToRight)
            .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        let renderer = ImageRenderer(content: framed)
        renderer.scale = PictureCheck.scale
        renderer.proposedSize = ProposedViewSize(size)
        renderer.isOpaque = true

        guard let rendered = renderer.cgImage else {
            XCTFail("Could not render \(name)", file: file, line: line)
            return
        }
        let renderedImage = UIImage(cgImage: rendered)

        if PictureCheck.isRecording {
            record(renderedImage, name: name, file: file, line: line)
            return
        }

        guard let url = Bundle(for: PictureBundleToken.self).url(forResource: name, withExtension: "png"),
              let reference = UIImage(contentsOfFile: url.path)?.cgImage else {
            attach(renderedImage, named: "\(name) (rendered)")
            XCTFail("No reference picture \(name).png in the test bundle. Record it with RECORD_PICTURES=1.", file: file, line: line)
            return
        }

        guard let actualBitmap = Bitmap(rendered), let referenceBitmap = Bitmap(reference) else {
            XCTFail("Could not read pixels for \(name)", file: file, line: line)
            return
        }

        guard actualBitmap.width == referenceBitmap.width, actualBitmap.height == referenceBitmap.height else {
            attach(UIImage(cgImage: reference), named: "\(name) (reference)")
            attach(renderedImage, named: "\(name) (rendered)")
            XCTFail("""
                \(name): size differs. Rendered \(actualBitmap.width)x\(actualBitmap.height) px, \
                reference \(referenceBitmap.width)x\(referenceBitmap.height) px.
                """, file: file, line: line)
            return
        }

        let match = actualBitmap.matchFraction(against: referenceBitmap, tolerance: PictureCheck.channelTolerance)
        guard match >= PictureCheck.requiredMatch else {
            attach(UIImage(cgImage: reference), named: "\(name) (reference)")
            attach(renderedImage, named: "\(name) (rendered)")
            if let difference = actualBitmap.differenceImage(against: referenceBitmap, tolerance: PictureCheck.channelTolerance) {
                attach(difference, named: "\(name) (difference)")
            }
            XCTFail(String(
                format: "%@: %.2f%% of pixels match the reference; %.0f%% needed (channel tolerance %d).",
                name, match * 100, PictureCheck.requiredMatch * 100, PictureCheck.channelTolerance
            ), file: file, line: line)
            return
        }
    }

    private func record(_ image: UIImage, name: String, file: StaticString, line: UInt) {
        let directory = PictureCheck.referencesDirectory
        let url = directory.appendingPathComponent("\(name).png")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            guard let data = image.pngData() else {
                XCTFail("Could not encode \(name) as PNG", file: file, line: line)
                return
            }
            try data.write(to: url)
            attach(image, named: "\(name) (recorded)")
            XCTFail("Recorded \(url.path). Run again without RECORD_PICTURES to compare.", file: file, line: line)
        } catch {
            XCTFail("Could not write \(url.path): \(error)", file: file, line: line)
        }
    }

    private func attach(_ image: UIImage, named name: String) {
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
