// Draws the KeyboardCleaner app icon (a keyboard with a padlock) as a 1024x1024 PNG.
// Usage: swift icon/make_icon.swift <output.png>

import AppKit

let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func shadow(_ blur: CGFloat, _ dy: CGFloat, _ alpha: CGFloat) -> NSShadow {
    let s = NSShadow()
    s.shadowBlurRadius = blur
    s.shadowOffset = NSSize(width: 0, height: -dy)
    s.shadowColor = NSColor.black.withAlphaComponent(alpha)
    return s
}

// Background: macOS-style rounded square (824pt content on a 1024 canvas)
let bgRect = NSRect(x: 100, y: 100, width: 824, height: 824)
let bg = NSBezierPath(roundedRect: bgRect, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
shadow(24, 10, 0.35).set()
color(0x2457C5).setFill()
bg.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(starting: color(0x5BA4F5), ending: color(0x1F4FB8))!.draw(in: bg, angle: -90)

// Keyboard body
let kb = NSRect(x: 168, y: 330, width: 688, height: 400)
let kbPath = NSBezierPath(roundedRect: kb, xRadius: 56, yRadius: 56)
NSGraphicsContext.saveGraphicsState()
shadow(30, 14, 0.35).set()
color(0xF4F6FA).setFill()
kbPath.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(starting: color(0xFFFFFF), ending: color(0xDDE3EC))!.draw(in: kbPath, angle: -90)

// Keys: 3 rows of square keys + a space bar row
let keyColor = color(0x3A4458)
let pad: CGFloat = 44, gap: CGFloat = 18
let cols = 7
let keyW = (kb.width - pad * 2 - gap * CGFloat(cols - 1)) / CGFloat(cols)
let keyH: CGFloat = 62
let rowOffsets: [CGFloat] = [0, keyW * 0.25, keyW * 0.5]
for row in 0..<3 {
    let y = kb.maxY - pad - keyH - CGFloat(row) * (keyH + gap)
    let count = row == 0 ? cols : cols - 1
    for c in 0..<count {
        let x = kb.minX + pad + rowOffsets[row] + CGFloat(c) * (keyW + gap)
        keyColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: x, y: y, width: keyW, height: keyH),
                     xRadius: 14, yRadius: 14).fill()
    }
}
let spaceY = kb.maxY - pad - keyH - 3 * (keyH + gap)
NSBezierPath(roundedRect: NSRect(x: kb.minX + pad + keyW + gap, y: spaceY,
                                 width: keyW * 4 + gap * 3, height: keyH),
             xRadius: 14, yRadius: 14).fill()

// Padlock (bottom right, overlapping the keyboard)
let lockBody = NSRect(x: 548, y: 168, width: 300, height: 236)
let shackleW: CGFloat = 46
let shackleR: CGFloat = 92
let shackleCX = lockBody.midX
let shackleBaseY = lockBody.maxY - 10

let shackle = NSBezierPath()
shackle.move(to: NSPoint(x: shackleCX - shackleR, y: shackleBaseY))
shackle.line(to: NSPoint(x: shackleCX - shackleR, y: shackleBaseY + 60))
shackle.appendArc(withCenter: NSPoint(x: shackleCX, y: shackleBaseY + 60), radius: shackleR,
                  startAngle: 180, endAngle: 0, clockwise: true)
shackle.line(to: NSPoint(x: shackleCX + shackleR, y: shackleBaseY))
shackle.lineWidth = shackleW
shackle.lineCapStyle = .round

NSGraphicsContext.saveGraphicsState()
shadow(26, 12, 0.4).set()
color(0xB9C2D0).setStroke()
shackle.stroke()
let bodyPath = NSBezierPath(roundedRect: lockBody, xRadius: 48, yRadius: 48)
color(0xFFB020).setFill()
bodyPath.fill()
NSGraphicsContext.restoreGraphicsState()

// Shackle highlight
let shackleShade = shackle.copy() as! NSBezierPath
shackleShade.lineWidth = shackleW - 18
color(0xE3E8EF).setStroke()
shackleShade.stroke()

// Body gradient + keyhole
NSGradient(starting: color(0xFFC94D), ending: color(0xF28C0F))!.draw(in: bodyPath, angle: -90)
color(0x5A3A08).setFill()
let holeC = NSPoint(x: lockBody.midX, y: lockBody.midY + 18)
NSBezierPath(ovalIn: NSRect(x: holeC.x - 30, y: holeC.y - 30, width: 60, height: 60)).fill()
NSBezierPath(roundedRect: NSRect(x: holeC.x - 13, y: holeC.y - 86, width: 26, height: 80),
             xRadius: 13, yRadius: 13).fill()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
