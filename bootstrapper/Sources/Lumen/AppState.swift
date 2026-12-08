import SwiftUI
import Combine

// All persisted settings — mirrors the Windows Settings class
struct LumenSettings: Codable {
    var theme: String = "Plush"
    var accent: String = ""
    var autoAttach: Bool = false
    var onTop: Bool = false
    var keepScript: Bool = true
    var launchRoblox: Bool = false
    var minimap: Bool = false
    var wordWrap: Bool = false
    var lineNumbers: Bool = true
    var fontSize: Int = 14
    var ligatures: Bool = false
    var smoothScroll: Bool = true
    var stickyScroll: Bool = false
    var folding: Bool = true
    var bracketColors: Bool = true
    var whitespace: Bool = false
    var cursorStyle: String = "Line"
    var cursorBlink: String = "Smooth"
    var suggestions: Bool = true
    var statusBar: Bool = true
    var hideOutput: Bool = false
    var autoOpenOutput: Bool = false
    var clearOnClose: Bool = false
    var maxLines: Int = 800
    var confirmClose: Bool = false
    var confirmClear: Bool = false
    var notices: Bool = true
    var noticeSeconds: Int = 3
    var tabs: [ScriptTab] = [ScriptTab(name: "Script 1", text: "loadstring(game:HttpGet(\"https://lum3n.lol/\"))()")]
    var activeTab: Int = 0
}

struct ScriptTab: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var text: String
}

@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var settings = LumenSettings()
    @Published var theme: LumenTheme = LumenTheme.all[0]
    @Published var toast: String = ""
    @Published var toastVisible: Bool = false
    @Published var page: LumenPage = .home

    private var toastTask: Task<Void, Never>?
    private static let settingsURL: URL = {
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Lumen")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("settings.json")
    }()

    private init() {
        load()
        theme = LumenTheme.all.first { $0.name == settings.theme } ?? LumenTheme.all[0]
    }

    func setTheme(_ t: LumenTheme) {
        theme = t
        settings.theme = t.name
        save()
    }

    func accentColor() -> Color {
        theme.accentColor(override: settings.accent)
    }

    func showToast(_ message: String) {
        guard settings.notices else { return }
        toast = message
        toastVisible = true
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(settings.noticeSeconds) * 1_000_000_000)
            if !Task.isCancelled { toastVisible = false }
        }
    }

    func save() {
        try? JSONEncoder().encode(settings).write(to: Self.settingsURL, options: .atomic)
    }

    private func load() {
        guard let data = try? Data(contentsOf: Self.settingsURL),
              let decoded = try? JSONDecoder().decode(LumenSettings.self, from: data) else { return }
        settings = decoded
    }

    static func partOfDay() -> String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 0..<5, 21...: return "Night"
        case 5..<8:        return "Sunrise"
        case 8..<12:       return "Morning"
        case 12..<17:      return "Afternoon"
        case 17..<20:      return "Sunset"
        default:           return "Evening"
        }
    }
}
