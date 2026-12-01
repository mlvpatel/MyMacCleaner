// Draws the Clearglass "layered glass panes" logo with CoreGraphics and writes PNGs.
// Usage: swift scripts/make_logo.swift <outdir>
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func makeContext(_ px: Int) -> CGContext {
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Work in a 1024 top-left coordinate space.
    ctx.translateBy(x: 0, y: CGFloat(px))
    ctx.scaleBy(x: CGFloat(px) / 1024, y: -CGFloat(px) / 1024)
    ctx.interpolationQuality = .high
    ctx.setShouldAntialias(true)
    return ctx
}

func write(_ ctx: CGContext, _ name: String) {
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(dest), "could not write \(name)")
}

func linear(_ ctx: CGContext, _ colors: [CGColor], from: CGPoint, to: CGPoint) {
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                       colors: colors as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func rounded(_ r: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

/// One frosted pane: tinted gradient body, bright top edge, hairline rim.
func pane(_ ctx: CGContext, _ r: CGRect, top: CGColor, bottom: CGColor, rim: CGFloat) {
    let path = rounded(r, 64)
    // Soft shadow under each pane gives the stack depth.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 18), blur: 36, color: rgb(0x1E2A78, 0.18))
    ctx.addPath(path); ctx.setFillColor(rgb(0xFFFFFF, 0.01)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(path); ctx.clip()
    linear(ctx, [top, bottom], from: CGPoint(x: r.minX, y: r.minY), to: CGPoint(x: r.maxX, y: r.maxY))
    // Specular sheen across the upper third.
    linear(ctx, [rgb(0xFFFFFF, 0.55), rgb(0xFFFFFF, 0)],
           from: CGPoint(x: r.midX, y: r.minY), to: CGPoint(x: r.midX, y: r.minY + r.height * 0.45))
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(rounded(r.insetBy(dx: 2, dy: 2), 62))
    ctx.setStrokeColor(rgb(0xFFFFFF, rim)); ctx.setLineWidth(4); ctx.strokePath()
    ctx.restoreGState()
}

/// The panes, centred in a 1024 square.
func drawPanes(_ ctx: CGContext) {
    let size = CGSize(width: 430, height: 320)
    let step: CGFloat = 92
    let origin = CGPoint(x: 512 - (size.width + 2 * step) / 2, y: 512 - (size.height + 2 * step) / 2)
    func rect(_ i: CGFloat) -> CGRect { CGRect(origin: CGPoint(x: origin.x + i * step, y: origin.y + i * step), size: size) }

    pane(ctx, rect(0), top: rgb(0x8B7CFF, 0.85), bottom: rgb(0x5B6CFF, 0.80), rim: 0.55)
    pane(ctx, rect(1), top: rgb(0x5FD0FF, 0.78), bottom: rgb(0x2E8BFF, 0.72), rim: 0.65)
    pane(ctx, rect(2), top: rgb(0xFFFFFF, 0.82), bottom: rgb(0xE6EEFF, 0.70), rim: 0.95)

    // Two list rows on the front pane: "review what was found".
    let front = rect(2)
    for (i, w) in [CGFloat(0.58), 0.38].enumerated() {
        let row = CGRect(x: front.minX + 58, y: front.minY + 104 + CGFloat(i) * 72, width: front.width * w, height: 30)
        ctx.addPath(rounded(row, 15))
        ctx.setFillColor(rgb(0x3D6BFF, i == 0 ? 0.85 : 0.45)); ctx.fillPath()
    }
}

/// Full app icon: Big Sur grid squircle (824 in 1024), light glass backdrop, drop shadow.
func appIcon(_ px: Int) -> CGContext {
    let ctx = makeContext(px)
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = rounded(tile, 185)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 10), blur: 28, color: rgb(0x000000, 0.22))
    ctx.addPath(tilePath); ctx.setFillColor(rgb(0xEEF3FF)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(tilePath); ctx.clip()
    linear(ctx, [rgb(0xFBFCFF), rgb(0xDCE6FF)], from: CGPoint(x: 512, y: 100), to: CGPoint(x: 512, y: 924))
    // Cool glow behind the stack.
    let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                          colors: [rgb(0x9DB8FF, 0.55), rgb(0x9DB8FF, 0)] as CFArray, locations: nil)!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 560, y: 560), startRadius: 0,
                           endCenter: CGPoint(x: 560, y: 560), endRadius: 420, options: [])
    drawPanes(ctx)
    ctx.restoreGState()

    ctx.addPath(rounded(tile.insetBy(dx: 1.5, dy: 1.5), 184))
    ctx.setStrokeColor(rgb(0x000000, 0.08)); ctx.setLineWidth(3); ctx.strokePath()
    return ctx
}

/// Menu bar template: alpha-only stack (macOS tints it for light, dark and highlighted bars).
func menuBarTemplate(_ px: Int) -> CGContext {
    let ctx = makeContext(px)
    let size = CGSize(width: 560, height: 430)
    let step: CGFloat = 130
    let origin = CGPoint(x: 512 - (size.width + 2 * step) / 2, y: 512 - (size.height + 2 * step) / 2)
    for i in 0..<3 {
        let r = CGRect(origin: CGPoint(x: origin.x + CGFloat(i) * step, y: origin.y + CGFloat(i) * step), size: size)
        ctx.addPath(rounded(r, 96))
        ctx.setFillColor(rgb(0x000000, [0.35, 0.6, 1.0][i])); ctx.fillPath()
        if i < 2 { continue }
        // Cut the list rows out of the front pane.
        ctx.saveGState(); ctx.setBlendMode(.clear)
        for (j, w) in [CGFloat(0.56), 0.36].enumerated() {
            ctx.addPath(rounded(CGRect(x: r.minX + 80, y: r.minY + 130 + CGFloat(j) * 110, width: r.width * w, height: 58), 29))
            ctx.fillPath()
        }
        ctx.restoreGState()
    }
    return ctx
}

let iconSizes: [(String, Int)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32), ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256), ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024),
]
for (name, px) in iconSizes { write(appIcon(px), name) }
for (name, px) in [("SidebarLogo.png", 26), ("SidebarLogo@2x.png", 52), ("SidebarLogo@3x.png", 78)] { write(appIcon(px), name) }
for (name, px) in [("MenuBarIcon.png", 18), ("MenuBarIcon@2x.png", 36)] { write(menuBarTemplate(px), name) }
write(appIcon(1024), "preview-1024.png")
write(menuBarTemplate(256), "preview-menubar-256.png")
print("wrote logo PNGs to \(outDir)")
