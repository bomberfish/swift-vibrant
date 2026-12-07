//
//  SwiftVibrantTests.swift
//  swift-vibrant-ios
//
//  Palettes of images made in the tests, on iOS and on macOS.
//

import XCTest
import CoreGraphics
@testable import SwiftVibrant

final class SwiftVibrantTests: XCTestCase {

    /// An image of `width` by `height` pixels whose pixel at (x, y) is
    /// `pixel(x, y)` (red, green, blue, alpha, alpha not multiplied in).
    private func makeImage(width: Int = 60, height: Int = 60, _ pixel: (Int, Int) -> (UInt8, UInt8, UInt8, UInt8)) -> PlatformImage {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        for y in 0..<height {
            for x in 0..<width {
                // A few steps of variation, as a picture has: a single flat
                // colour is a degenerate case for the quantizer.
                let jitter = (x * 7 + y * 13) % 17 - 8
                func vary(_ value: UInt8) -> UInt8 { UInt8(min(max(Int(value) + jitter, 0), 255)) }
                let (r0, g0, b0, a) = pixel(x, y)
                let (r, g, b) = (vary(r0), vary(g0), vary(b0))
                let alpha = Int(a)
                let offset = (y * width + x) * 4
                bytes[offset + 0] = UInt8(Int(r) * alpha / 255)
                bytes[offset + 1] = UInt8(Int(g) * alpha / 255)
                bytes[offset + 2] = UInt8(Int(b) * alpha / 255)
                bytes[offset + 3] = a
            }
        }
        let context = CGContext(
            data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let cgImage = context.makeImage()!
        #if canImport(UIKit)
        return PlatformImage(cgImage: cgImage)
        #else
        return PlatformImage(cgImage: cgImage, size: CGSize(width: width, height: height))
        #endif
    }

    private func palette(of image: PlatformImage, quality: Int = 1) -> Palette {
        return Vibrant.from(image).quality(quality).getPalette()
    }

    func testASolidColourIsTheVibrantSwatch() {
        let palette = palette(of: makeImage { _, _ in (220, 40, 30, 255) })
        guard let vibrant = palette.Vibrant else { return XCTFail("no vibrant swatch") }
        XCTAssertGreaterThan(vibrant.r, 190)
        XCTAssertLessThan(vibrant.g, 80)
        XCTAssertLessThan(vibrant.b, 80)
    }

    func testChannelsAreInTheRightOrder() {
        let blue = palette(of: makeImage { _, _ in (20, 60, 230, 255) })
        guard let vibrant = blue.Vibrant else { return XCTFail("no vibrant swatch") }
        XCTAssertGreaterThan(vibrant.b, 180)
        XCTAssertLessThan(vibrant.r, 80)
    }

    func testSwatchesComeFromDifferentPartsOfTheImage() {
        // Dull brown for most of it, a stripe of vivid orange, a dark and a light band.
        let image = makeImage { x, y in
            switch y {
            case 0..<8: return (230, 130, 15, 255)
            case 8..<14: return (30, 20, 14, 255)
            case 14..<20: return (225, 220, 210, 255)
            default: return (120, 90, 70, 255)
            }
        }
        let palette = palette(of: image)
        XCTAssertNotNil(palette.Vibrant)
        XCTAssertNotNil(palette.Muted)
        if let vibrant = palette.Vibrant { XCTAssertGreaterThan(vibrant.hsl.1, 0.5) }
        if let muted = palette.Muted { XCTAssertLessThan(muted.hsl.1, 0.45) }
        if let dark = palette.DarkMuted ?? palette.DarkVibrant { XCTAssertLessThan(dark.hsl.2, 0.45) }
    }

    func testClearPixelsAreLeftOut() {
        // Half clear, half green: the palette is green, not a mix with the clear half.
        let image = makeImage { x, _ in x < 30 ? (0, 0, 0, 0) : (30, 200, 60, 255) }
        let palette = palette(of: image)
        guard let vibrant = palette.Vibrant else { return XCTFail("no vibrant swatch") }
        XCTAssertGreaterThan(vibrant.g, 150)
        XCTAssertLessThan(vibrant.r, 90)
    }

    func testScalingByMaxDimensionStillGivesThePalette() {
        let image = makeImage(width: 200, height: 100) { _, _ in (220, 40, 30, 255) }
        let palette = Vibrant.from(image).maxDimension(40).getPalette()
        XCTAssertNotNil(palette.Vibrant)
    }

    func testPlatformColorsRoundTrip() {
        let color = rgbToUIColor(200, 100, 50)
        let rgb = uiColorToRgb(color)
        XCTAssertEqual(rgb.0, 200)
        XCTAssertEqual(rgb.1, 100)
        XCTAssertEqual(rgb.2, 50)
        let hsl = uiColorToHsl(color)
        XCTAssertEqual(hsl.0, 20.0 / 360, accuracy: 0.01)
    }

    func testSwatchTextColoursFollowTheSwatch() {
        let dark = Swatch((20, 20, 20), 10)
        let light = Swatch((240, 240, 240), 10)
        XCTAssertEqual(dark.bodyTextColor, PlatformColor.white)
        XCTAssertEqual(light.bodyTextColor, PlatformColor.black)
    }
}
