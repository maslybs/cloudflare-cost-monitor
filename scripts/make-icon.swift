import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Original gauge icon, rendered at each native iconset size.
let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
let variants = [(16,1),(16,2),(32,1),(32,2),(128,1),(128,2),(256,1),(256,2),(512,1),(512,2)]
for (size, scale) in variants {
  let n = size * scale
  let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
  c.setFillColor(red: 0.94, green: 0.39, blue: 0.10, alpha: 1)
  c.addPath(CGPath(roundedRect: CGRect(x: 72, y: 72, width: 880, height: 880), cornerWidth: 205, cornerHeight: 205, transform: nil))
  c.fillPath()
  c.setStrokeColor(red: 1, green: 1, blue: 1, alpha: 1)
  c.setLineWidth(62); c.setLineCap(.round)
  c.addArc(center: CGPoint(x: 512, y: 470), radius: 265, startAngle: .pi * 0.13, endAngle: .pi * 0.87, clockwise: false)
  c.strokePath()
  c.setLineWidth(49)
  for i in 0...4 {
    let angle = CGFloat.pi * (0.18 + 0.16 * Double(i))
    let a = CGPoint(x: 512 + cos(angle) * 205, y: 470 + sin(angle) * 205)
    let b = CGPoint(x: 512 + cos(angle) * 230, y: 470 + sin(angle) * 230)
    c.move(to: a); c.addLine(to: b); c.strokePath()
  }
  c.setLineWidth(65)
  c.move(to: CGPoint(x: 512, y: 470)); c.addLine(to: CGPoint(x: 650, y: 631)); c.strokePath()
  c.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
  c.fillEllipse(in: CGRect(x: 451, y: 409, width: 122, height: 122))
  let filename = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
  let output = CGImageDestinationCreateWithURL(directory.appendingPathComponent(filename) as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(output, c.makeImage()!, nil)
  guard CGImageDestinationFinalize(output) else { fatalError("Unable to create icon") }
}
