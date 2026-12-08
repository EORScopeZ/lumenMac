import SwiftUI

struct LumenTheme: Identifiable, Equatable {
    let name: String
    let accent: String
    let ink: String
    let hue: Double
    let sat: Double
    let wash: String
    let wash2: String
    let strength: Double
    let greeting: [String]
    let hero: String

    var id: String { name }

    static func == (lhs: LumenTheme, rhs: LumenTheme) -> Bool { lhs.name == rhs.name }

    private static let u = "https://images.unsplash.com/photo-"
    static let all: [LumenTheme] = [
        LumenTheme(name: "Plush",     accent: "#ff3b9a", ink: "#ffffff", hue: 0.915, sat: 0.34, wash: "#ff2f8e", wash2: "#9b5cff", strength: 0.22, greeting: ["#ffd3e8","#ff7ab9","#e8388f"], hero: u+"1580838368578-2eb2f83a2672?w=1600&q=82&fm=jpg"),
        LumenTheme(name: "Amethyst",  accent: "#7b45ff", ink: "#ffffff", hue: 0.76,  sat: 0.5,  wash: "#9b3fc4", wash2: "#5b6cff", strength: 0.24, greeting: ["#efe8ff","#d4b8ff","#a48bff"], hero: u+"1684446116392-051d581d1a77?w=1600&q=82&fm=jpg"),
        LumenTheme(name: "Classic",   accent: "#ececec", ink: "#0b0b0b", hue: 0.63,  sat: 0.12, wash: "#7f9dff", wash2: "#b9a6ff", strength: 0.2,  greeting: ["#f2f5ff","#c3cde6","#8e9bb8"], hero: u+"1543359278-18e6c95a483c?w=1600&q=82&fm=jpg"),
        LumenTheme(name: "Natural",   accent: "#3cf08a", ink: "#04140a", hue: 0.4,   sat: 0.3,  wash: "#2ee67d", wash2: "#1fc7d4", strength: 0.13, greeting: ["#d6ffe7","#7df3ae","#2fc874"], hero: u+"1476970980147-71209edbfa4f?w=1600&q=82&fm=jpg"),
        LumenTheme(name: "Sapphire",  accent: "#356ae6", ink: "#ffffff", hue: 0.61,  sat: 0.45, wash: "#2f6bff", wash2: "#22c7ee", strength: 0.22, greeting: ["#e8f0ff","#a9c4ff","#6d98ff"], hero: u+"1753792344130-9772d0bdd0f2?w=1600&h=1000&fit=crop&q=82&fm=jpg"),
        LumenTheme(name: "Ember",     accent: "#ff7f24", ink: "#1a0d03", hue: 0.07,  sat: 0.3,  wash: "#ff6a1a", wash2: "#ff3d6e", strength: 0.16, greeting: ["#ffeedd","#ffc08a","#ff8a3d"], hero: u+"1759503408354-8cfa8a13115e?w=1600&q=82&fm=jpg"),
    ]

    // Replicates tinted() from lumen.lua / Theme.cs
    func tint(value: Double, alpha: Double = 1.0) -> Color {
        let s = value < 0.2 ? sat : sat * 0.45
        let v = min(1.0, value * 1.06)
        let h = hue * 6
        let c = v * s
        let x = c * (1 - abs(h.truncatingRemainder(dividingBy: 2) - 1))
        let m = v - c
        let hi = Int(h)
        let (r, g, b): (Double, Double, Double)
        switch hi {
        case 0: (r, g, b) = (c, x, 0)
        case 1: (r, g, b) = (x, c, 0)
        case 2: (r, g, b) = (0, c, x)
        case 3: (r, g, b) = (0, x, c)
        case 4: (r, g, b) = (x, 0, c)
        default:(r, g, b) = (c, 0, x)
        }
        return Color(red: r + m, green: g + m, blue: b + m, opacity: alpha)
    }

    func accentColor(override: String) -> Color {
        Color(hex: override.isEmpty ? accent : override)
    }

    var captions: String {
        switch name {
        case "Plush":     return "Deep hot pink"
        case "Amethyst":  return "Rich violet on deep plum"
        case "Classic":   return "Cool graphite with a silver glow"
        case "Natural":   return "Phosphor green on black"
        case "Sapphire":  return "Royal blue on midnight navy"
        case "Ember":     return "Molten orange on charcoal"
        default:          return ""
        }
    }
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .init(charactersIn: "#"))
        if s.count == 6 { s += "ff" }
        let v = UInt64((try? /[0-9a-fA-F]{8}/.wholeMatch(in: s)) != nil ? UInt64(s, radix: 16) ?? 0 : 0) ?? 0
        self.init(
            red:   Double((v >> 24) & 0xff) / 255,
            green: Double((v >> 16) & 0xff) / 255,
            blue:  Double((v >>  8) & 0xff) / 255,
            opacity: Double( v        & 0xff) / 255
        )
    }

    static func hex(_ s: String, alpha: Double = 1.0) -> Color {
        var c = Color(hex: s)
        return c.opacity(alpha)
    }
}
