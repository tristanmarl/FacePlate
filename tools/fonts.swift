// Bitmap fonts for the watches without Garmin's vector Roboto Condensed: `swift tools/fonts.swift` makes
// shared/fonts-<screen width>, each with fonts.xml, .fnt and .png. Their line heights are the ones that
// getVectorFont has for the same size, so both kinds of watch look alike.
// Font: Roboto Condensed by Christian Robertson, Apache License 2.0, from the Connect IQ SDK's fonts on this Mac.
import AppKit

let widths = [218, 260, 390, 416, 454]
// Sizes on a face of 454 x 454, as source-bitmap/Font.mc has them.
let sizes = [
    "Bold": [172, 72, 60, 48, 44, 43, 41, 40, 38, 36, 32, 28, 24],
    "Regular": [172, 59, 44, 43, 41, 40, 36, 32, 28, 24],
]
// The date can be in the watch's language, always in capitals.
let dateSizes = ["Bold": [72, 60, 43, 36], "Regular": [59, 43]]

let time = Array("0123456789:".unicodeScalars)
let ascii = (32...126).map { Unicode.Scalar($0)! } + ["°"]
func capitals(_ ranges: ClosedRange<Int>...) -> [Unicode.Scalar] {
    ranges.joined().compactMap { Unicode.Scalar($0) }.filter { $0.properties.isUppercase }
}
// Latin-1 and Latin Extended-A, Romanian S and T with comma, Greek with tonos, Russian, Ukrainian and Bulgarian.
let date = ascii + capitals(0xC0...0x17F, 0x218...0x21B, 0x386...0x3AB, 0x401...0x401, 0x404...0x407,
                            0x410...0x42F, 0x490...0x490)

let home = FileManager.default.homeDirectoryForCurrentUser
let shared = URL(fileURLWithPath: #filePath).resolvingSymlinksInPath().deletingLastPathComponent()
    .deletingLastPathComponent().appendingPathComponent("shared")

func descriptor(_ weight: String) -> CTFontDescriptor {
    let file = home.appendingPathComponent(
        "Library/Application Support/Garmin/ConnectIQ/Fonts/RobotoCondensed-\(weight).ttf")
    guard let all = CTFontManagerCreateFontDescriptorsFromURL(file as CFURL) as? [CTFontDescriptor] else {
        fatalError("No font: RobotoCondensed-\(weight).ttf")
    }
    return all[0]
}

// One BMFont: the glyphs in rows on one gray picture.
func write(_ name: String, _ font: CTFontDescriptor, height: Int, characters: [Unicode.Scalar], to folder: URL) throws {
    // 1.172 em is the line height of Roboto.
    let face = CTFontCreateWithFontDescriptor(font, CGFloat(height) / 1.172, nil)
    let base = Int(CTFontGetAscent(face).rounded())
    var glyphs: [(id: UInt32, glyph: CGGlyph, box: CGRect, advance: Int)] = []
    for character in characters {
        var code = UniChar(character.value)
        var glyph = CGGlyph(0)
        guard CTFontGetGlyphsForCharacters(face, &code, &glyph, 1) else {
            fatalError("\(name) lacks U+\(String(character.value, radix: 16))")
        }
        var bounds = CGRect.zero
        var advance = CGSize.zero
        CTFontGetBoundingRectsForGlyphs(face, .horizontal, &glyph, &bounds, 1)
        CTFontGetAdvancesForGlyphs(face, .horizontal, &glyph, &advance, 1)
        // Whole pixels around it. An accent on a capital can reach above the line, its yoffset is negative then.
        let box = bounds.isEmpty ? CGRect.zero : bounds.integral
        glyphs.append((character.value, glyph, box, Int(advance.width.rounded())))
    }

    // About as wide as high, with one pixel around each glyph.
    let area = glyphs.reduce(0) { $0 + Int($1.box.width + 2) * Int($1.box.height + 2) }
    var width = 128
    while width * width < area {
        width *= 2
    }
    var places: [(x: Int, y: Int)] = []
    var x = 1, y = 1, row = 0
    for item in glyphs {
        let w = Int(item.box.width), h = Int(item.box.height)
        if x + w + 1 > width {
            x = 1
            y += row + 2
            row = 0
        }
        places.append((x, y))
        x += w + 2
        row = max(row, h)
    }
    let total = y + row + 1

    let picture = CGContext(data: nil, width: width, height: total, bitsPerComponent: 8, bytesPerRow: width,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!
    picture.setFillColor(gray: 0, alpha: 1)
    picture.fill(CGRect(x: 0, y: 0, width: width, height: total))
    picture.setFillColor(gray: 1, alpha: 1)
    picture.setShouldSmoothFonts(false)
    var characterLines = ""
    for (item, place) in zip(glyphs, places) {
        var glyph = item.glyph
        var origin = CGPoint(x: CGFloat(place.x) - item.box.minX, y: CGFloat(total - place.y) - item.box.maxY)
        CTFontDrawGlyphs(face, &glyph, &origin, 1, picture)
        characterLines += "char id=\(item.id) x=\(place.x) y=\(place.y) width=\(Int(item.box.width)) "
            + "height=\(Int(item.box.height)) xoffset=\(Int(item.box.minX)) yoffset=\(base - Int(item.box.maxY)) "
            + "xadvance=\(item.advance) page=0 chnl=15\n"
    }
    let png = NSBitmapImageRep(cgImage: picture.makeImage()!).representation(using: .png, properties: [:])!
    try png.write(to: folder.appendingPathComponent(name + ".png"))
    let header = "info face=\"\(name)\" size=\(height) bold=0 italic=0 charset=\"\" unicode=1 stretchH=100 smooth=1 "
        + "aa=1 padding=0,0,0,0 spacing=1,1 outline=0\n"
        + "common lineHeight=\(height) base=\(base) scaleW=\(width) scaleH=\(total) pages=1 packed=0 alphaChnl=0 "
        + "redChnl=0 greenChnl=0 blueChnl=0\n"
        + "page id=0 file=\"\(name).png\"\nchars count=\(glyphs.count)\n"
    try (header + characterLines).write(to: folder.appendingPathComponent(name + ".fnt"), atomically: true,
                                        encoding: .utf8)
}

for screen in widths {
    let folder = shared.appendingPathComponent("fonts-\(screen)")
    try? FileManager.default.removeItem(at: folder)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var list = "<fonts>\n"
    for weight in ["Bold", "Regular"] {
        let font = descriptor(weight)
        for size in sizes[weight]! {
            let name = weight.lowercased() + String(size)
            let characters = size == 172 ? time : dateSizes[weight]!.contains(size) ? date : ascii
            // As toScreen() rounds.
            let height = Int((Double(size * screen) / 454).rounded())
            try write(name, font, height: height, characters: characters, to: folder)
            list += "    <font id=\"\(name)\" filename=\"\(name).fnt\" antialias=\"true\"/>\n"
        }
    }
    try (list + "</fonts>\n").write(to: folder.appendingPathComponent("fonts.xml"), atomically: true, encoding: .utf8)
}
