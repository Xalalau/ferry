import SwiftUI
import UIKit
import XCTest
@testable import Ferry

/// External proof only: render the production TagPills over app-owned surfaces. This is a component
/// rendering measurement, not an interactive app screenshot or a physical-device accessibility claim.
@MainActor
final class ThemeTagRendering: XCTestCase {
    private let parents: [(String, Color)] = [
        ("canvas", FerryTheme.canvas), ("panel", FerryTheme.panel),
        ("outgoing", FerryTheme.outgoing), ("selected", FerryTheme.selected)
    ]

    func testNativeTagCompositionInLightAndDark() throws {
        var rows: [[String: Any]] = []
        XCTAssertEqual(TagColor.allCases.count, 27)
        for scheme in [ColorScheme.light, .dark] {
            let mode = scheme == .dark ? "dark" : "light"
            let traits = UITraitCollection(traitsFrom: [
                UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light),
                UITraitCollection(accessibilityContrast: .normal)
            ])
            var rendered: UIImage?
            traits.performAsCurrent {
                let renderer = ImageRenderer(content: table.environment(\.colorScheme, scheme)
                    .environment(\.colorSchemeContrast, .standard).dynamicTypeSize(.large))
                renderer.scale = 1
                renderer.isOpaque = true
                rendered = renderer.uiImage
            }
            let image = try XCTUnwrap(rendered)
            let pixels = try XCTUnwrap(image.cgImage)
            XCTAssertEqual(pixels.width, 640)
            XCTAssertEqual(pixels.height, TagColor.allCases.count * 32)
            let picture = XCTAttachment(image: image)
            picture.name = "tag-pill-native-" + mode
            picture.lifetime = .keepAlways
            add(picture)

            for (row, color) in TagColor.allCases.enumerated() {
                for (column, parent) in parents.enumerated() {
                    // The pill's left inset is six points. At x=4, vertical center, no text or
                    // rounded edge is sampled. The solid .primary patch shares the exact style
                    // used by TagPills; it avoids measuring an antialiased glyph.
                    let background = try pixel(pixels, x: column * 160 + 4, y: row * 32 + 16)
                    let foreground = try pixel(pixels, x: column * 160 + 136, y: row * 32 + 16)
                    let backing = try pixel(pixels, x: column * 160 + 152, y: row * 32 + 16)
                    let expectedBacking = resolvedRGB(UIColor(parent.1), traits: traits)
                    for channel in 0..<3 {
                        XCTAssertEqual(backing[channel], expectedBacking[channel], accuracy: 2.0 / 255,
                                       "The renderer must resolve the requested parent appearance.")
                    }
                    let first = luminance(foreground), second = luminance(background)
                    let score = (max(first, second) + 0.05) / (min(first, second) + 0.05)
                    rows.append(["appearance": mode, "tag": color.rawValue, "parent": parent.0,
                                 "pill_rgb": background, "primary_rgb": foreground, "backing_rgb": backing,
                                 "resolved_tint_rgb": resolvedRGB(color.uiColor, traits: traits),
                                 "contrast": score])
                    XCTAssertGreaterThanOrEqual(score, 4.5, "\(mode) / \(color.rawValue) / \(parent.0)")
                }
            }
        }
        let data = try JSONSerialization.data(withJSONObject: [
            "kind": "ImageRenderer of production TagPills; normal contrast and Large Dynamic Type; sRGB pixel samples, not whole-screen acceptance",
            "columns": parents.map { $0.0 }, "rows": rows
        ], options: [.prettyPrinted, .sortedKeys])
        let receipt = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
        receipt.name = "tag-pill-native-contrast.json"
        receipt.lifetime = .keepAlways
        add(receipt)
    }

    private var table: some View {
        VStack(spacing: 0) {
            ForEach(TagColor.allCases) { color in
                HStack(spacing: 0) {
                    ForEach(parents.indices, id: \.self) { index in
                        HStack(spacing: 0) {
                            TagPills(tags: [TagInfo(id: "fixture", name: "Tag", color: color, timelineID: nil)])
                                .frame(width: 128, height: 32, alignment: .leading)
                            Rectangle().fill(.primary).frame(width: 16, height: 16)
                        }
                        .frame(width: 160, height: 32, alignment: .leading)
                        .background(parents[index].1)
                    }
                }
            }
        }
    }

    private func pixel(_ image: CGImage, x: Int, y: Int) throws -> [Double] {
        let crop = try XCTUnwrap(image.cropping(to: CGRect(x: CGFloat(x), y: CGFloat(y), width: 1, height: 1)))
        var bytes = [UInt8](repeating: 0, count: 4)
        return try bytes.withUnsafeMutableBytes { buffer in
            let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
            let context = try XCTUnwrap(CGContext(data: buffer.baseAddress, width: 1, height: 1,
                bitsPerComponent: 8, bytesPerRow: 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(crop, in: CGRect(x: 0, y: 0, width: 1, height: 1))
            let channels = buffer.bindMemory(to: UInt8.self)
            XCTAssertEqual(channels[3], 255, "Only fully composited pixels are compared.")
            return (0..<3).map { Double(channels[$0]) / 255 }
        }
    }

    private func luminance(_ channels: [Double]) -> Double {
        let linear = channels.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return zip(linear, [0.2126, 0.7152, 0.0722]).reduce(0) { $0 + $1.0 * $1.1 }
    }

    private func resolvedRGB(_ color: UIColor, traits: UITraitCollection) -> [Double] {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        XCTAssertTrue(color.resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha))
        XCTAssertEqual(alpha, 1, accuracy: 0.001)
        return [Double(red), Double(green), Double(blue)]
    }
}
