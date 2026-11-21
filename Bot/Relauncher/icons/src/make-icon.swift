import AppKit

let args = CommandLine.arguments
let logo = NSImage(contentsOfFile: args[1])!
let out = args[2]
let S: CGFloat = 1024

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

// macOS icon grid: 824pt tile centred on a 1024 canvas, ~185pt corner radius
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let path = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

let rgb = CGColorSpaceCreateDeviceRGB()
func c(_ v: CGFloat, _ a: CGFloat = 1) -> CGColor { NSColor(srgbRed: v, green: v, blue: v * 1.04, alpha: a).cgColor }

// drop shadow under the tile
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 26, color: NSColor.black.withAlphaComponent(0.30).cgColor)
ctx.addPath(path); ctx.setFillColor(c(0.15)); ctx.fillPath()
ctx.restoreGState()

// body: soft charcoal, lighter at the top
ctx.saveGState()
ctx.addPath(path); ctx.clip()
ctx.drawLinearGradient(CGGradient(colorsSpace: rgb, colors: [c(0.20), c(0.12)] as CFArray, locations: [0, 1])!,
                       start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])

// inner white glow hugging the edge (stroke's blurred shadow, clipped to the tile)
ctx.setShadow(offset: .zero, blur: 44, color: NSColor.white.withAlphaComponent(0.55).cgColor)
ctx.addPath(path); ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.30).cgColor); ctx.setLineWidth(18); ctx.strokePath()
ctx.restoreGState()

// crisp rim: brighter on top, fading toward the bottom
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: tile.insetBy(dx: 1.5, dy: 1.5), cornerWidth: 183, cornerHeight: 183, transform: nil))
ctx.setLineWidth(3); ctx.replacePathWithStrokedPath(); ctx.clip()
ctx.drawLinearGradient(CGGradient(colorsSpace: rgb, colors: [NSColor.white.withAlphaComponent(0.45).cgColor, NSColor.white.withAlphaComponent(0.12).cgColor] as CFArray, locations: [0, 1])!,
                       start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])
ctx.restoreGState()

// logo, ~58% of tile width, optically nudged up a touch
let w = tile.width * 0.58
let h = w * logo.size.height / logo.size.width
let r = CGRect(x: tile.midX - w / 2, y: tile.midY - h / 2 + 12, width: w, height: h)
logo.draw(in: r, from: .zero, operation: .sourceOver, fraction: 1)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
