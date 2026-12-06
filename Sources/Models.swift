// ConsoleHome for iPhone and iPad - the apps on the home screen and the home menu styles.
import SwiftUI

struct Tile: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var url: String
    var color: String
    var symbol: String

    // apps that are usually on an iPhone; a tile opens the app through its link (or the App Store when it is missing)
    static let presets: [Tile] = [
        Tile(name: "Minecraft", url: "minecraft://", color: "#3C8527", symbol: "cube.fill"),
        Tile(name: "Roblox", url: "roblox://", color: "#4A4F57", symbol: "square.stack.3d.up.fill"),
        Tile(name: "YouTube", url: "youtube://", color: "#D93025", symbol: "play.rectangle.fill"),
        Tile(name: "Discord", url: "discord://", color: "#5865F2", symbol: "bubble.left.and.bubble.right.fill"),
        Tile(name: "Spotify", url: "spotify://", color: "#1DB954", symbol: "music.note"),
        Tile(name: "Netflix", url: "nflx://", color: "#B20710", symbol: "film.fill"),
        Tile(name: "Twitch", url: "twitch://", color: "#9146FF", symbol: "tv.fill"),
        Tile(name: "TikTok", url: "snssdk1233://", color: "#202020", symbol: "music.note.tv"),
        Tile(name: "Photos", url: "photos-redirect://", color: "#F2A33A", symbol: "photo.on.rectangle"),
        Tile(name: "Web", url: "https://www.google.com", color: "#1E88E5", symbol: "globe"),
    ]

    static var defaults: [Tile] { Array(presets.prefix(5)) }

    static let palette = ["#3C8527", "#1E88E5", "#5865F2", "#9146FF", "#E0457B", "#D93025", "#F2A33A", "#1DB954", "#00A3A3", "#4A4F57", "#202020"]
    static let symbols = ["gamecontroller.fill", "cube.fill", "square.stack.3d.up.fill", "play.rectangle.fill", "music.note", "film.fill",
                          "tv.fill", "globe", "bubble.left.and.bubble.right.fill", "photo.on.rectangle", "book.fill", "star.fill",
                          "car.fill", "sportscourt.fill", "puzzlepiece.fill", "paintbrush.fill", "camera.fill", "app.fill"]
}

struct TileDraft: Identifiable {
    let id = UUID()
    var index: Int?
    var name = ""
    var url = ""
    var color = "#1E88E5"
    var symbol = "app.fill"
}

enum HomeStyle: String, CaseIterable, Codable {
    case modern, crossbar, bright, channels

    var title: String {
        switch self {
        case .modern: return "Modern"
        case .crossbar: return "Cross Bar"
        case .bright: return "Bright"
        case .channels: return "Channels"
        }
    }
}

enum HomeItem: Equatable {
    case tile(Int)
    case music
    case add
}

struct MenuEntry {
    var label: String
    var symbol: String = "circle"
    var value: (() -> String)? = nil
    var act: (Int) -> Void          // 0 = A, -1 / +1 = left / right
}

struct MenuState {
    var title: String
    var entries: [MenuEntry]
    var sel: Int = 0
    var back: (() -> Void)? = nil
}

struct XItem {
    var title: String
    var symbol: String
    var color: String
    var value: String? = nil
    var act: (Int) -> Void
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let a, r, g, b: Double
        if s.count == 8 {
            a = Double((v >> 24) & 0xFF) / 255; r = Double((v >> 16) & 0xFF) / 255; g = Double((v >> 8) & 0xFF) / 255; b = Double(v & 0xFF) / 255
        } else {
            a = 1; r = Double((v >> 16) & 0xFF) / 255; g = Double((v >> 8) & 0xFF) / 255; b = Double(v & 0xFF) / 255
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
