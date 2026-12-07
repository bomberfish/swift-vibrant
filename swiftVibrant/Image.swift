//
//  Image.swift
//  swift-vibrant-ios
//
//  Created by Bryce Dougherty on 5/3/20.
//  Copyright © 2020 Bryce Dougherty. All rights reserved.
//

import CoreGraphics
import Foundation

public class Image {
    var image: PlatformImage
    
    /// The pixels of the image, once scaled: kept as a CGImage so that
    /// both platforms read them the same way.
    private var cgImage: CGImage?
    
    init(image: PlatformImage) {
        self.image = image
        self.cgImage = image.vibrantCGImage
    }
    
    func applyFilter(_ filter: Filter)->[UInt8] {
        guard let imageData = self.getImageData() else {
            return []
        }
        var pixels = imageData
        let n = pixels.count / 4
        var offset: Int
        var r, g, b, a: UInt8
        
        for i in 0..<n {
            offset = i * 4
            r = pixels[offset + 0]
            g = pixels[offset + 1]
            b = pixels[offset + 2]
            a = pixels[offset + 3]
            
            if (!filter.f(r,g,b,a)) {
                pixels[offset + 3] = 0
            }
        }
        return pixels
    }
    
    func getImageData()->[UInt8]? {
        guard let cgImage = self.cgImage else {
            return nil
        }
        return Image.makeBytes(from: cgImage)
    }
    
    func scaleTo(size maxSize: CGFloat?, quality: Int) {
        let width = image.vibrantSize.width
        let height = image.vibrantSize.height
        
        var ratio:CGFloat = 1.0
        if maxSize != nil && maxSize! > 0 {
            let maxSide = max(width, height)
            if maxSide > CGFloat(maxSize!) {
                ratio = CGFloat(maxSize!) / maxSide
            }
        } else {
            ratio = 1 / CGFloat(quality)
        }
        if ratio < 1 {
            self.scale(by: ratio)
        }
    }
    
    func scale(by scale: CGFloat) {
        guard let cgImage = self.cgImage else { return }
        self.cgImage = Image.scaleImage(cgImage, by: scale)
    }
    
    private static func scaleImage(_ imageRef: CGImage, by scale: CGFloat)->CGImage {
        if scale == 1 { return imageRef }
        
        let width = max(Int((CGFloat(imageRef.width) * scale).rounded()), 1)
        let height = max(Int((CGFloat(imageRef.height) * scale).rounded()), 1)
        
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
                return imageRef
        }
        context.interpolationQuality = .medium
        context.draw(imageRef, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage() ?? imageRef
    }
    
    private static func makeBytes(from cgImage: CGImage) -> [UInt8]? {
        if isCompatibleImage(cgImage) {
            return makeBytesFromCompatibleImage(cgImage)
        } else {
            return makeBytesFromIncompatibleImage(cgImage)
        }
    }
    
    private static func isCompatibleImage(_ cgImage: CGImage) -> Bool {
        guard let colorSpace = cgImage.colorSpace else {
            return false
        }
        if colorSpace.model != .rgb {
            return false
        }
        let bitmapInfo = cgImage.bitmapInfo
        let alpha = bitmapInfo.rawValue & CGBitmapInfo.alphaInfoMask.rawValue
        let alphaRequirement = (alpha == CGImageAlphaInfo.noneSkipLast.rawValue)
        let byteOrder = bitmapInfo.rawValue & CGBitmapInfo.byteOrderMask.rawValue
        let byteOrderRequirement = (byteOrder == 0 || byteOrder == CGBitmapInfo.byteOrder32Big.rawValue)
        if !(alphaRequirement && byteOrderRequirement) {
            return false
        }
        if cgImage.bitsPerComponent != 8 {
            return false
        }
        if cgImage.bitsPerPixel != 32 {
            return false
        }
        if cgImage.bytesPerRow != cgImage.width * 4 {
            return false
        }
        return true
    }
    private static func makeBytesFromCompatibleImage(_ image: CGImage) -> [UInt8]? {
        guard let dataProvider = image.dataProvider else {
            return nil
        }
        guard let data = dataProvider.data else {
            return nil
        }
        let length = CFDataGetLength(data)
        var rawData = [UInt8](repeating: 0, count: length)
        CFDataGetBytes(data, CFRange(location: 0, length: length), &rawData)
        return rawData
    }

    private static func makeBytesFromIncompatibleImage(_ image: CGImage) -> [UInt8]? {
        let width = image.width
        let height = image.height
        var rawData = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &rawData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 4 * width,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
                return nil
        }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        // The context holds colour multiplied by alpha; the filters and the
        // quantizer want it as it was.
        for offset in stride(from: 0, to: rawData.count, by: 4) {
            let alpha = Int(rawData[offset + 3])
            if alpha > 0 && alpha < 255 {
                for part in 0..<3 {
                    rawData[offset + part] = UInt8(min(Int(rawData[offset + part]) * 255 / alpha, 255))
                }
            }
        }
        return rawData
    }
}
