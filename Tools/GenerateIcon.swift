import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let sizes = [16, 32, 128, 256, 512]
let colors = (background: CGColor(red: 0.086, green: 0.106, blue: 0.137, alpha: 1), accent: CGColor(red: 0.388, green: 0.400, blue: 0.945, alpha: 1), white: CGColor(red: 0.941, green: 0.965, blue: 0.988, alpha: 1), green: CGColor(red: 0.247, green: 0.725, blue: 0.314, alpha: 1))

func writeIcon(size: Int, name: String) throws {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { throw NSError(domain: "RepoDoctorIcon", code: 1) }
    let s = CGFloat(size)
    context.setFillColor(colors.background); context.fill(CGRect(x: 0, y: 0, width: s, height: s))
    context.setFillColor(colors.accent); context.addPath(CGPath(roundedRect: CGRect(x: s * 0.20, y: s * 0.28, width: s * 0.60, height: s * 0.49), cornerWidth: s * 0.04, cornerHeight: s * 0.04, transform: nil)); context.fillPath()
    context.setStrokeColor(colors.white); context.setLineWidth(max(2, s * 0.04)); context.setLineCap(.round)
    for y in [0.38, 0.49, 0.60, 0.70] { context.move(to: CGPoint(x: s * 0.29, y: s * y)); context.addLine(to: CGPoint(x: s * (y == 0.49 ? 0.58 : 0.67), y: s * y)); context.strokePath() }
    context.setFillColor(colors.green); context.fillEllipse(in: CGRect(x: s * 0.61, y: s * 0.59, width: s * 0.22, height: s * 0.22))
    context.setStrokeColor(colors.background); context.setLineWidth(max(2, s * 0.03)); context.move(to: CGPoint(x: s * 0.665, y: s * 0.70)); context.addLine(to: CGPoint(x: s * 0.70, y: s * 0.665)); context.addLine(to: CGPoint(x: s * 0.77, y: s * 0.745)); context.strokePath()
    guard let image = context.makeImage(), let destination = CGImageDestinationCreateWithURL(output.appendingPathComponent(name) as CFURL, UTType.png.identifier as CFString, 1, nil) else { throw NSError(domain: "RepoDoctorIcon", code: 2) }
    CGImageDestinationAddImage(destination, image, nil); guard CGImageDestinationFinalize(destination) else { throw NSError(domain: "RepoDoctorIcon", code: 3) }
}

try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
for size in sizes { try writeIcon(size: size, name: "icon_\(size)x\(size).png"); try writeIcon(size: size * 2, name: "icon_\(size)x\(size)@2x.png") }
