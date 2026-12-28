import CoreGraphics
import Foundation
import ImageIO

let path = CommandLine.arguments[1]
for n in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let size = n * scale
    let c = CGContext(
      data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
    let bounds = CGRect(x: 92, y: 92, width: 840, height: 840)
    c.addPath(CGPath(roundedRect: bounds, cornerWidth: 192, cornerHeight: 192, transform: nil))
    c.clip()
    let colors =
      [
        CGColor(red: 0.090, green: 0.137, blue: 0.235, alpha: 1),
        CGColor(red: 0.090, green: 0.137, blue: 0.235, alpha: 1),
      ] as CFArray
    c.drawLinearGradient(
      CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil)!,
      start: CGPoint(x: 100, y: 90), end: CGPoint(x: 900, y: 920),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.setStrokeColor(CGColor(red: 0.905, green: 0.847, blue: 0.863, alpha: 1))
    c.setLineWidth(47)
    c.setLineCap(.round)
    for i in [175, 270] {
      c.addArc(
        center: CGPoint(x: 470, y: 563), radius: CGFloat(i), startAngle: 1.8, endAngle: 3.3,
        clockwise: false)
      c.strokePath()
    }
    c.translateBy(x: 549, y: 484)
    c.rotate(by: -0.45)
    func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) {
      c.addPath(
        CGPath(
          roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r,
          transform: nil))
      c.fillPath()
    }
    c.setFillColor(CGColor(red: 0.953, green: 0.941, blue: 0.91, alpha: 1))
    rect(-106, -303, 212, 606, 56)
    c.setFillColor(CGColor(red: 0.478, green: 0.188, blue: 0.271, alpha: 1))
    rect(-64, 166, 128, 41, 8)
    rect(-20, 122, 40, 128, 8)
    rect(-44, -11, 88, 88, 44)
    for y in [-130.0, -213.0] { rect(-29, y, 58, 58, 29) }
    let name = "icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
    let url = URL(fileURLWithPath: path).appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, c.makeImage()!, nil)
    CGImageDestinationFinalize(dest)
  }
}
