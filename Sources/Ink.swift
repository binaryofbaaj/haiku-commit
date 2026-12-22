import Foundation

// A small sumi-e style picture: misty mountains, and one image for the day's mood.
enum Ink {
    static func paint(_ poem: Poem, width w: Int, height h: Int, seed: UInt64) -> Canvas {
        var c = Canvas(w, h)
        var rng = Seeded(seed)
        var horizon = [Int](repeating: h, count: w) // the moon sets behind the peaks
        let s = Int(seed % 997)

        // Two ridges of peaks, the far one pale, each fading into mist below its ridgeline.
        for layer in 0..<2 {
            let far = layer == 0
            let base = Double(h) * (far ? 0.62 : 0.86)
            var peaks: [(x: Double, height: Double, width: Double)] = []
            for _ in 0..<(far ? 3 : 2) {
                peaks.append((Double(w) * rng.next(), Double(h) * (far ? 0.38 + 0.2 * rng.next() : 0.25 + 0.15 * rng.next()),
                              Double(w) * (far ? 0.12 + 0.1 * rng.next() : 0.18 + 0.12 * rng.next())))
            }
            func top(_ x: Int) -> Int {
                var height = 0.0
                for p in peaks {
                    let d = abs(Double(x) - p.x) / p.width
                    height = max(height, p.height * max(0, 1 - d * d * 0.9 - d * 0.25))
                }
                height += (fbm(Double(x) * 0.25, Double(layer) * 7, s + layer, octaves: 3) - 0.5) * (far ? 1.6 : 1.2)
                return Int((base - height).rounded())
            }
            let ridge = (0...w).map(top)
            for x in 0..<w { horizon[x] = min(horizon[x], ridge[x]) }
            let shade: [UInt8] = far ? [245, 243, 241, 239, 237] : [252, 249, 246, 243, 240]
            for x in 0..<w {
                let t = ridge[x]
                guard t < h else { continue }
                let slope = ridge[x + 1] - t
                let edge: Unicode.Scalar = slope < 0 ? "/" : slope > 0 ? "\\" : (ridge[max(0, x - 1)] > t ? "/" : "_")
                if t >= 0 { c.put(x, t, x > 0 && ridge[x - 1] < t && slope < 0 ? "V" : edge, shade[0]) }
                // Strokes run down the slope and thin out: ink on wet paper.
                for y in max(0, t + 1)..<h {
                    let depth = Double(y - t)
                    let wash = (far ? 2.4 : 3.6) - depth + (fbm(Double(x) * 0.5, Double(y) * 0.8, s + 9 + layer, octaves: 2) - 0.5) * 3
                    guard wash > 0 else { continue }
                    let k = min(shade.count - 1, Int(depth))
                    let glyph: Unicode.Scalar = wash > 2 ? (slope < 0 ? "/" : slope > 0 ? "\\" : ":") : wash > 1 ? ":" : "."
                    c.put(x, y, glyph, shade[k])
                }
            }
        }
        // The moon (full and large on a release day).
        let big = poem.mood == .release || poem.mood == .rest
        let mx = Int(Double(w) * (0.62 + 0.25 * rng.next())), my = big ? h / 3 : 2
        let r = big ? 2.3 : 1.3
        for y in 0..<h { for x in 0..<w {
            let d = hypot(Double(x - mx) / 2, Double(y - my))
            if d < r && y < horizon[x] { c.put(x, y, d < r - 0.8 ? "@" : "o", d < r - 0.8 ? 230 : 187) }
        }}

        // Mist between the ridges.
        for y in Int(Double(h) * 0.6)..<Int(Double(h) * 0.72) { for x in 0..<w where fbm(Double(x) * 0.15, Double(y) * 0.9, s + 3, octaves: 2) > 0.62 {
            c.put(x, y, "~", 238)
        }}

        // One image for the mood of the day.
        switch poem.mood {
        case .fix: // rain
            for i in 0..<(w * h / 15) {
                let x = Int(rng.next() * Double(w)), y = Int(rng.next() * Double(h - 1))
                c.put(x, y, "/", i % 3 == 0 ? 246 : 240)
            }
        case .grow: // a plum branch with blossom
            var x = 0.0, y = Double(h) * 0.35
            for k in 0..<Int(Double(w) * 0.45) {
                c.put(Int(x), Int(y), k % 7 == 3 ? "\\" : "_", 137)
                if rng.next() < 0.22 {
                    c.put(Int(x), Int(y) - 1, rng.next() < 0.6 ? "*" : "o", [218, 211, 225].randomElement()!)
                }
                x += 1; y += rng.next() < 0.3 ? 0.4 : 0
            }
        case .prune: // falling leaves
            for _ in 0..<(w / 3) {
                c.put(Int(rng.next() * Double(w)), Int(rng.next() * Double(h - 2)), [",", "`", "'", "~"].randomElement()!,
                      [130, 166, 172, 136].randomElement()!)
            }
        case .reshape: // wind
            for k in 0..<4 {
                let y0 = 1 + k * max(1, h / 6)
                let x0 = Int(rng.next() * Double(w / 2))
                for x in x0..<min(w, x0 + w / 3) { c.put(x, y0 + Int(sin(Double(x) * 0.4) * 0.8), "~", 247) }
            }
        case .merge: // two streams becoming one
            for y in (h / 2)..<h {
                let u = Double(y - h / 2) / Double(h / 2)
                let a = Int(Double(w) * (0.3 + 0.17 * u)), b = Int(Double(w) * (0.7 - 0.17 * u))
                c.put(a, y, "\\", 110); if b > a + 1 { c.put(b, y, "/", 110) } else { c.put(a + 1, y, "|", 110) }
            }
        case .test: // a raked stone garden
            for y in (h - 4)..<h { for x in 0..<w { c.put(x, y, y % 2 == 0 ? "=" : "-", 240) } }
            for k in 0..<3 { c.text(Int(Double(w) * (0.25 + 0.22 * Double(k))), h - 3 + k % 2, "(@)", 246) }
        case .write: // one brush stroke and a drop of ink
            let y = h / 3
            for x in Int(Double(w) * 0.1)..<Int(Double(w) * 0.55) {
                let thick = sin(Double(x) / Double(w) * 5.5)
                c.put(x, y + Int(thick), thick > 0.3 ? "#" : "=", 252)
            }
            c.put(Int(Double(w) * 0.58), y + 2, "•", 252)
        case .release: // a little boat on the water below the moon
            for x in 0..<w { c.put(x, h - 2, "~", x % 3 == 0 ? 110 : 67) }
            c.text(mx - 3, h - 3, "\\___/", 180); c.text(mx - 1, h - 5, "|\\", 252); c.text(mx - 1, h - 4, "|_\\", 252)
        case .work: // a crow on a bare branch
            let by = h / 4
            for x in 0..<Int(Double(w) * 0.4) { c.put(x, by + (x > w / 5 ? 1 : 0), "_", 137) }
            c.text(Int(Double(w) * 0.28), by - 1, "\\v/", 250)
        case .rest: // still water with the moon in it
            for x in 0..<w { c.put(x, h - 2, x % 4 == 0 ? "~" : "-", 60) }
            c.text(mx - 1, h - 1, "-o-", 187)
        }

        // A red seal in the corner, the way ink paintings are signed.
        c.text(w - 3, h - 1, "印", 160)
        return c
    }
}
