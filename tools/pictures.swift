// The drawing part of tools/pictures.py. The same file in TimeFirst and TimeFirst Pilot.
// pictures window <pid>             the number of the simulator's window
// pictures tf|pp <captures> <docs>  all pictures of an app, from captures 00.png, 01.png, ...
// pictures gif <captures> <docs>    the animation of TimeFirst Pilot
import AppKit
import ImageIO

let a = CommandLine.arguments, space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ v: Int) -> CGColor { CGColor(colorSpace: space, components: [CGFloat(v >> 16 & 255) / 255, CGFloat(v >> 8 & 255) / 255, CGFloat(v & 255) / 255, 1])! }
func context(_ w: Int, _ h: Int) -> CGContext { let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!; c.interpolationQuality = .high; return c }
func load(_ f: String) -> CGImage { CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: f) as CFURL, nil)!, 0, nil)! }
func png(_ i: CGImage, _ f: String) { try! NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: f)); print(f, i.width, i.height, try! Data(contentsOf: URL(fileURLWithPath: f)).count / 1000, "kB") }
func jpg(_ i: CGImage, _ f: String) { var q = 0.94; while true { let d = NSBitmapImageRep(cgImage: i).representation(using: .jpeg, properties: [.compressionFactor: q])!; if d.count < 146000 { try! d.write(to: URL(fileURLWithPath: f)); print(f, d.count / 1000, "kB, quality", String(format: "%.2f", q)); return }; q -= 0.02 } }
func small(_ i: CGImage, _ w: Int, _ h: Int) -> CGImage { let c = context(w, h); c.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h)); return c.makeImage()! }
let fonts = NSHomeDirectory() + "/Library/Application Support/Garmin/ConnectIQ/Fonts/RobotoCondensed-"
func line(_ t: String, _ f: String, _ size: CGFloat, _ v: Int) -> CTLine {
    let font = CTFontCreateWithFontDescriptor((CTFontManagerCreateFontDescriptorsFromURL(URL(fileURLWithPath: fonts + f + ".ttf") as CFURL) as! [CTFontDescriptor])[0], size, nil)
    return CTLineCreateWithAttributedString(NSAttributedString(string: t, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): color(v)]))
}
func width(_ l: CTLine) -> CGFloat { CGFloat(CTLineGetTypographicBounds(l, nil, nil, nil)) }
/// The face out of a capture of the simulator's window, in sRGB (the display's own colors are too pale), with
/// a round mask: the watch around it is not ours.
func face(_ f: String) -> CGImage {
    let i = load(f)
    guard i.width == 1364, i.height == 1938 else { print("The window is \(i.width) x \(i.height), not 1364 x 1938: needs the fr965 at 100 % on a Retina display."); exit(1) }
    let c = context(454, 454); c.setFillColor(color(0)); c.fill(CGRect(x: 0, y: 0, width: 454, height: 454))
    c.addEllipse(in: CGRect(x: 0.5, y: 0.5, width: 453, height: 453)); c.clip()
    c.draw(i.cropping(to: CGRect(x: 228, y: 526, width: 908, height: 908))!, in: CGRect(x: 0, y: 0, width: 454, height: 454)); return c.makeImage()!
}
let BG = 0x12202C, W = 0xF4F6F8, G = 0xAEBAC4, EDGE = 0x2B3C4A
let NAMES = ["Blue", "Green", "Lime", "Yellow", "Orange", "Pink", "Violet", "Silver"], HEX = [0x5CC4FF, 0x78FFA2, 0xA6E22E, 0xE8F53C, 0xFF6A1F, 0xFF7AC0, 0xB79BFF, 0xB4C0CC]
/// Drawn twice as large, y counts from the top, the y of a text is its baseline.
final class Page {
    let c: CGContext, w: Int, h: Int
    init(_ w: Int, _ h: Int, _ bg: Int = BG) { self.w = w; self.h = h; c = context(2 * w, 2 * h); c.setFillColor(color(bg)); c.fill(CGRect(x: 0, y: 0, width: 2 * w, height: 2 * h)); c.translateBy(x: 0, y: CGFloat(2 * h)); c.scaleBy(x: 2, y: 2) }
    func put(_ l: CTLine, _ x: CGFloat, _ y: CGFloat, _ align: CGFloat = 0) { c.textPosition = CGPoint(x: x - width(l) * align, y: -y); CTLineDraw(l, c) }
    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ v: Int) { c.setFillColor(color(v)); c.fillEllipse(in: CGRect(x: x - r, y: -y - r, width: 2 * r, height: 2 * r)) }
    /// A round screen: the face on black with a thin edge.
    func screen(_ i: CGImage, _ x: CGFloat, _ y: CGFloat, _ dia: CGFloat) {
        let r = dia / 2, e = max(2, dia * 0.008), m = (r - e) * 0.95; dot(x, y, r, EDGE)
        c.saveGState(); c.addEllipse(in: CGRect(x: x - r + e, y: -y - r + e, width: 2 * (r - e), height: 2 * (r - e))); c.clip(); dot(x, y, r, 0)
        c.draw(i, in: CGRect(x: x - m, y: -y - m, width: 2 * m, height: 2 * m)); c.restoreGState()
    }
    func done() -> CGImage { small(c.makeImage()!, w, h) }
}
func card(_ title: String, _ sub: String) -> Page { let p = Page(800, 800); p.put(line(title, "Bold", 76, W), 400, 92, 0.5); p.put(line(sub, "Regular", 40, G), 400, 146, 0.5); return p }
func pair(_ title: String, _ sub: String, _ l: CGImage, _ r: CGImage, _ ln: String, _ rn: String) -> CGImage { let p = card(title, sub); for (i, t, x) in [(l, ln, CGFloat(203)), (r, rn, 597)] { p.screen(i, x, 420, 384); p.put(line(t, "Bold", 46, W), x, 684, 0.5) }; return p.done() }
func cover(_ i: CGImage) -> CGImage { let p = Page(500, 500); p.screen(i, 250, 250, 452); return p.done() }
func hero(_ name: String, _ lines: [String], _ front: CGImage, _ back: CGImage, _ accent: Int) -> CGImage {
    let p = Page(1440, 720); p.screen(back, 1330, 430, 400); p.screen(front, 1010, 355, 590)
    var y: CGFloat = name == "" ? 390 : 330; let t = line("Time", "Bold", 124, W); p.put(t, 84, y); p.put(line("First", "Bold", 124, accent), 84 + width(t), y)
    if name != "" { y += 122; p.put(line(name, "Bold", 124, W), 84, y) }; y += 76
    for l in lines { p.put(line(l, "Regular", 42, G), 86, y); y += 56 }; return p.done()
}
/// The first picture: the face with names around it.
func labeled(_ i: CGImage, _ tf: Bool) -> CGImage {
    let page = tf ? card("TIME FIRST", "Then the date, then your data") : card("PILOT LOOK", "Large numerals, wide hands, a clear dial")
    let c = page.c, X: CGFloat = 400, Y: CGFloat = 484, m: CGFloat = 217
    // Everything below the title a little higher, for the line at the bottom.
    c.saveGState(); c.translateBy(x: 0, y: 16)
    page.screen(i, X, Y, 464)
    /// A point of the 454 px face on the card.
    func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: X + (x - 227) * m / 227, y: Y + (y - 227) * m / 227) }
    func polar(_ degrees: CGFloat, _ r: CGFloat) -> CGPoint { at(227 + r * sin(degrees * .pi / 180), 227 - r * cos(degrees * .pi / 180)) }
    /// Bold name, gray second line, and a line through the points to the target.
    func label(_ name: String, _ more: String, _ x: CGFloat, _ y: CGFloat, right: Bool, _ points: [CGPoint], dot: Bool = true) {
        let n = line(name, "Bold", 38, 0xF4F6F8); page.put(n, right ? x - width(n) : x, y)
        if more != "" { let l = line(more, "Regular", 34, 0xAEBAC4); page.put(l, right ? x - width(l) : x, y + 38) }
        c.setStrokeColor(color(0xFFB020)); c.setLineWidth(3); c.setLineJoin(.round); c.setLineCap(.round)
        c.move(to: CGPoint(x: points[0].x, y: -points[0].y)); for p in points.dropFirst() { c.addLine(to: CGPoint(x: p.x, y: -p.y)) }; c.strokePath()
        if dot { page.dot(points.last!.x, points.last!.y, 6.5, 0xFFB020) }
    }
    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
    if tf {
        label("Body Battery", "or another value", 28, 214, right: false, [p(236, 202), p(290, 202), polar(-22, 219)])
        label("Date", "", 772, 330, right: true, [p(692, 318), p(660, 318), at(394, 124)])
        label("Time", "", 772, 496, right: true, [p(686, 484), at(382, 227)])
        label("Battery", "", 28, 496, right: false, [p(150, 484), at(24, 227)])
        label("4 fields", "you choose", 28, 700, right: false, [p(158, 688), p(206, 688), at(79, 362)])
        label("Step goal", "or another value", 772, 700, right: true, [p(608, 688), p(566, 688), polar(151, 219)])
    } else {
        label("Battery", "or another value", 28, 214, right: false, [p(150, 202), p(346, 202), at(212, 48)])
        label("Step goal", "or another value", 772, 214, right: true, [p(608, 202), p(546, 202), polar(39, 216)])
        label("Date", "", 772, 424, right: true, [p(692, 412), p(664, 412), at(407, 203)])
        label("3 fields", "you choose", 28, 700, right: false, [p(158, 688), p(190, 688), at(59, 246)])
        label("Next sunset", "or sunrise", 772, 700, right: true, [p(650, 662), polar(123.5, 221)], dot: false)
    }
    c.restoreGState()
    // Many look for them in the store app first.
    page.put(line("Settings are on the watch, not in the phone app", "Bold", 32, W), 400, 786, 0.5)
    return page.done()
}
/// All values a field can show, with the icons as the face draws them: on black, rows of six, 56 px apart. The names are short forms of NAMES, in the order of FIELDS.
func values(_ shot: CGImage, _ tf: Bool) -> CGImage {
    var names = ["Weather", "Chance of rain", "UV index", "Wind", "High / low", "Air pressure*", "Sunrise / sunset", "Heart rate", "Steps", "Active calories", "Body Battery", "Sleep score*", "Stress", "Recovery time", "Intensity minutes", "Weekly run", "Weekly bike", "Floors climbed", "Battery", "Battery days", "Solar*", "Notifications", "Next event", "Week number", "2nd time zone", "Altitude", "VO2 max", "Respiration", "Pulse Ox"]
    if !tf { names.insert("Digital time", at: 24) }
    let p = card("\(names.count) VALUES", "Pick any for your \(tf ? "four" : "three") fields")
    for (i, n) in names.enumerated() {
        let x = CGFloat(38 + 250 * (i % 3)), y = CGFloat(198 + 58 * (i / 3)), icon = CGRect(x: 228 + 2 * (60 + i % 6 * 56), y: 526 + 2 * (80 + i / 6 * 60), width: 108, height: 108)
        // Screen leaves the card where the picture is black.
        p.c.saveGState(); p.c.setBlendMode(.screen); p.c.draw(shot.cropping(to: icon)!, in: CGRect(x: x - 4, y: -y - 27, width: 54, height: 54)); p.c.restoreGState()
        if n == "Digital time" { p.put(line("10:08", "Bold", 21, W), x + 23, y + 8, 0.5) }
        p.put(line(n, "Regular", 26, W), x + 54, y + 9)
    }
    p.put(line("* on watches that offer it", "Regular", 24, G), 400, 782, 0.5); return p.done()
}
func bytes(_ i: CGImage) -> [UInt8] { let c = context(i.width, i.height); c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height)); return Array(UnsafeBufferPointer(start: c.data!.assumingMemoryBound(to: UInt8.self), count: i.width * i.height * 4)) }
switch a[1] {
case "window":
    for w in CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]] where w["kCGWindowOwnerPID"] as! Int == Int(a[2])! && (w["kCGWindowName"] as? String ?? "").contains("CIQ Simulator") { print(w["kCGWindowNumber"]!); break }
case "tf", "pp":
    let tf = a[1] == "tf", F = (0..<(tf ? 13 : 12)).map { face(a[2] + String(format: "/%02d.png", $0)) }, o = a[3] + "/store"
    jpg(values(load(a[2] + (tf ? "/13.png" : "/12.png")), tf), o + (tf ? "/screen-02-values.jpg" : "/screen-03-values.jpg"))
    let grid = card("EIGHT COLORS", "Pick one with a live preview")
    for i in 0..<8 { let x = CGFloat(106 + 196 * (i % 4)), y = CGFloat(300 + i / 4 * 300); grid.screen(F[i], x, y, 186); grid.put(line(NAMES[i], "Bold", 38, HEX[i]), x, y + 135, 0.5) }
    jpg(grid.done(), o + "/screen-05-colors.jpg")
    if tf {
        let data = card("YOUR DATA", "As much or as little as you like")
        for (n, t, x, y) in [(3, "Everything", CGFloat(400), CGFloat(296)), (12, "Two fields", 203, 610), (9, "Time and date", 597, 610)] { data.screen(F[n], x, y, 246); data.put(line(t, "Bold", 36, W), x, y + 161, 0.5) }
        jpg(data.done(), o + "/screen-03-your-data.jpg")
        jpg(pair("ALWAYS-ON", "Time and date, or all your data", F[10], F[11], "Time and date", "All data"), o + "/screen-04-always-on.jpg")
        jpg(labeled(F[3], true), o + "/screen-01-time-first.jpg")
        png(cover(F[3]), o + "/cover-500.png"); png(hero("", ["Big, readable digital watch face", "for AMOLED and MIP watches"], F[3], F[8], HEX[3]), o + "/hero-1440x720.png")
    } else {
        jpg(labeled(F[0], false), o + "/screen-02-pilot-look.jpg")
        jpg(pair("THE DATA MAKES WAY", "Fields move aside for the hands", F[0], F[10], "10:08", "12:30"), o + "/screen-01-data-makes-way.jpg")
        jpg(pair("ALWAYS-ON", "Only the hands, or the whole dial", F[8], F[9], "Hands", "Whole dial"), o + "/screen-04-always-on.jpg")
        png(cover(F[0]), o + "/cover-500.png"); png(hero("Pilot", ["Clean analog watch face.", "The data makes way for", "the hands."], F[0], F[11], HEX[0]), o + "/hero-1440x720.png")
    }
case "gif":
    let F = (0..<31).map { face(a[2] + String(format: "/%02d.png", $0)) }
    gif(F.map { let p = Page(600, 600); p.put(line("THE DATA MAKES WAY", "Bold", 49, 0xEEF1F3), 300, 68, 0.5); p.screen($0, 300, 345, 480); return small(p.done(), 500, 500) }, a[3] + "/store/screen-01-data-makes-way.gif", 96, 146)
    gif(F.map { small($0, 480, 480) }, a[3] + "/makes-way.gif", 96, 1000)
default: print("?")
}

/// Global palette by median cut, each frame has only the pixels that changed. Fewer colors until it fits in limit kB.
func gif(_ frames: [CGImage], _ path: String, _ most: Int, _ limit: Int) {
    let w = frames[0].width, h = frames[0].height, B = calm(frames.map(bytes), w, h)
    var colors = most, data = encode(B, w, h, colors)
    while data.count > limit * 1000 { colors -= 8; data = encode(B, w, h, colors) }
    try! data.write(to: URL(fileURLWithPath: path)); print(path, w, h, colors, "colors", data.count / 1000, "kB")
}
func encode(_ B: [[UInt8]], _ w: Int, _ h: Int, _ colors: Int) -> Data {
    var hist: [Int: Int] = [:]
    for (n, b) in B.enumerated() where n % 5 == 0 { for p in 0..<w * h { hist[((Int(b[p * 4]) >> 2) << 16) | ((Int(b[p * 4 + 1]) >> 2) << 8) | (Int(b[p * 4 + 2]) >> 2), default: 0] += 1 } }
    typealias E = (c: [Int], n: Int)
    var boxes: [[E]] = [hist.map { ([($0.key >> 16) << 2, (($0.key >> 8) & 255) << 2, ($0.key & 255) << 2], $0.value) }]
    func spread(_ b: [E]) -> (Int, Int) { var best = (0, 0); for k in 0..<3 { let v = b.map { $0.c[k] }, s = v.max()! - v.min()!; if s > best.1 { best = (k, s) } }; return best }
    while boxes.count < colors {
        guard let i = boxes.indices.filter({ boxes[$0].count > 1 }).max(by: { Double(spread(boxes[$0]).1) * pow(Double(boxes[$0].reduce(0) { $0 + $1.n }), 0.35) < Double(spread(boxes[$1]).1) * pow(Double(boxes[$1].reduce(0) { $0 + $1.n }), 0.35) }) else { break }
        let k = spread(boxes[i]).0, s = boxes[i].sorted { $0.c[k] < $1.c[k] }, total = s.reduce(0) { $0 + $1.n }; var sum = 0, cut = 1
        for (j, e) in s.enumerated() { sum += e.n; if sum * 2 >= total { cut = min(max(1, j), s.count - 1); break } }
        boxes[i] = Array(s[..<cut]); boxes.append(Array(s[cut...]))
    }
    let pal = boxes.map { b -> [Int] in let t = b.reduce(0) { $0 + $1.n }; return (0..<3).map { k in b.reduce(0) { $0 + $1.c[k] * $1.n } / t } }
    var near: [Int: UInt8] = [:]
    func index(_ r: Int, _ g: Int, _ b: Int) -> UInt8 { let key = (r << 16) | (g << 8) | b; if let n = near[key] { return n }; var best = 0, d = Int.max; for (n, p) in pal.enumerated() { let q = (p[0] - r) * (p[0] - r) * 2 + (p[1] - g) * (p[1] - g) * 4 + (p[2] - b) * (p[2] - b) * 3; if q < d { d = q; best = n } }; near[key] = UInt8(best); return UInt8(best) }
    let bits = 8, clear = UInt8(pal.count); var size = 1; while size < bits && 1 << size < pal.count + 1 { size += 1 }
    var out = Data("GIF89a".utf8); func u16(_ v: Int) { out.append(UInt8(v & 255)); out.append(UInt8(v >> 8)) }
    u16(w); u16(h); out.append(UInt8(0xF0 | (size - 1))); out.append(0); out.append(0)
    for n in 0..<1 << size { for k in 0..<3 { out.append(n < pal.count ? UInt8(pal[n][k]) : 0) } }
    out.append(contentsOf: [0x21, 0xFF, 11]); out.append(Data("NETSCAPE2.0".utf8)); out.append(contentsOf: [3, 1, 0, 0, 0])
    var shown = [UInt8](repeating: clear, count: w * h), from = B[0]
    for (n, b) in B.enumerated() {
        var frame = [UInt8](repeating: clear, count: w * h), l = w, r = 0, t = h, m = 0
        for p in 0..<w * h {
            if n > 0 && abs(Int(b[p * 4]) - Int(from[p * 4])) + abs(Int(b[p * 4 + 1]) - Int(from[p * 4 + 1])) + abs(Int(b[p * 4 + 2]) - Int(from[p * 4 + 2])) < 36 { continue }
            let i = index((Int(b[p * 4]) >> 2) << 2, (Int(b[p * 4 + 1]) >> 2) << 2, (Int(b[p * 4 + 2]) >> 2) << 2); for k in 0..<3 { from[p * 4 + k] = b[p * 4 + k] }
            if n == 0 || i != shown[p] { frame[p] = i; shown[p] = i; l = min(l, p % w); r = max(r, p % w); t = min(t, p / w); m = max(m, p / w) }
        }
        if l > r { l = 0; r = 0; t = 0; m = 0 }
        let ms = n == 0 ? 140 : (n == B.count - 1 ? 90 : 22)
        out.append(contentsOf: [0x21, 0xF9, 4, 0x05]); u16(ms); out.append(clear); out.append(0); out.append(0x2C); u16(l); u16(t); u16(r - l + 1); u16(m - t + 1); out.append(0); out.append(UInt8(max(2, size)))
        var data: [UInt8] = [], acc = 0, have = 0, codeSize = max(2, size) + 1, table: [Int: Int] = [:]; let CLR = 1 << max(2, size); var next = CLR + 2
        func emit(_ c: Int) { acc |= c << have; have += codeSize; while have >= 8 { data.append(UInt8(acc & 255)); acc >>= 8; have -= 8 } }
        emit(CLR); var cur = -1
        for y in t...m { for x in l...r { let v = Int(frame[y * w + x]); if cur < 0 { cur = v; continue }
            if let c = table[(cur << 8) | v] { cur = c } else { emit(cur); if next < 4096 { table[(cur << 8) | v] = next; if next == 1 << codeSize { codeSize += 1 }; next += 1 } else { emit(CLR); table = [:]; next = CLR + 2; codeSize = max(2, size) + 1 }; cur = v } } }
        emit(cur); emit(CLR + 1); if have > 0 { data.append(UInt8(acc & 255)) }
        var k = 0; while k < data.count { let e = min(255, data.count - k); out.append(UInt8(e)); out.append(contentsOf: data[k..<k + e]); k += e }; out.append(0)
    }
    out.append(0x3B); return out
}

/// Less noise for the animation: the dark gradient without its dither, and what stays the same in most frames is exactly the same.
func calm(_ raw: [[UInt8]], _ w: Int, _ h: Int) -> [[UInt8]] {
    let limit = 60
    var B = raw.map { b -> [UInt8] in
        var o = b
        for y in 0..<h { for x in 0..<w {
            let p = (y * w + x) * 4; if max(b[p], b[p + 1], b[p + 2]) > UInt8(limit) { continue }
            var t = [0, 0, 0], n = 0
            for dy in -4...4 { for dx in -2...2 { let X = x + dx, Y = y + dy; if X < 0 || Y < 0 || X >= w || Y >= h { continue }; let q = (Y * w + X) * 4; if max(b[q], b[q + 1], b[q + 2]) > UInt8(limit) { continue }; for k in 0..<3 { t[k] += Int(b[q + k]) }; n += 1 } }
            for k in 0..<3 { o[p + k] = UInt8(t[k] / n) }
        } }
        return o
    }
    for p in 0..<w * h {
        var m = [0, 0, 0]
        for k in 0..<3 { m[k] = B.map { Int($0[p * 4 + k]) }.sorted()[B.count / 2] }
        for n in B.indices { if (0..<3).reduce(0, { $0 + abs(Int(B[n][p * 4 + $1]) - m[$1]) }) < 40 { for k in 0..<3 { B[n][p * 4 + k] = UInt8(m[k]) } } }
    }
    return B
}
