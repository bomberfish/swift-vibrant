//
//  Platform.swift
//  swift-vibrant-ios
//
//  The image and colour types of the platform: UIKit on iOS (and
//  anything else with it), AppKit on macOS.
//

import Foundation
import CoreGraphics

#if canImport(UIKit)
import UIKit
public typealias PlatformImage = UIImage
public typealias PlatformColor = UIColor
#elseif canImport(AppKit)
import AppKit
public typealias PlatformImage = NSImage
public typealias PlatformColor = NSColor
#endif

extension PlatformImage {
    /// The image's size in points.
    var vibrantSize: CGSize { size }

    /// The image as a CGImage, if it has bitmap content.
    var vibrantCGImage: CGImage? {
        #if canImport(UIKit)
        return cgImage
        #else
        return cgImage(forProposedRect: nil, context: nil, hints: nil)
        #endif
    }
}
