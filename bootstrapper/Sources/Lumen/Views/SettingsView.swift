import SwiftUI

enum SettingsTab: String, CaseIterable {
    case general = "General"
    case editor  = "Editor"
    case behaviour = "Behaviour"
    case themes  = "Themes"
}

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @State private var tab: SettingsTab = .general

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                ForEach(SettingsTab.allCases, id: \.self) { t in
                    SettingsPill(label: t.rawValue, selected: tab == t)
                        .onTapGesture { withAnimation(.easeInOut(duration: 0.2)) { tab = t } }
                }
                Spacer()
            }
            .padding(.horizontal, 32)
            .padding(.top, 20)
            .padding(.bottom, 14)

            ScrollView {
                Group {
                    switch tab {
                    case .general:   GeneralTab()
                    case .editor:    EditorTab()
                    case .behaviour: BehaviourTab()
                    case .themes:    ThemesTab()
                    }
                }
                .transition(.opacity)
                .padding(.horizontal, 32)
                .padding(.bottom, 20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct SettingsPill: View {
    @EnvironmentObject var state: AppState
    let label: String
    let selected: Bool
    @State private var hovered = false

    var body: some View {
        Text(label)
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(selected ? .white : Color(white: 1, opacity: 0.45))
            .padding(.horizontal, 16)
            .frame(height: 32)
            .background(
                Capsule()
                    .fill(selected ? state.theme.tint(value: 0.17, alpha: 0.78) : (hovered ? state.theme.tint(value: 0.1, alpha: 0.4) : .clear))
                    .overlay(Capsule().stroke(selected ? Color.white.opacity(0.12) : .clear, lineWidth: 1))
            )
            .scaleEffect(hovered && !selected ? 1.03 : 1.0)
            .animation(.spring(duration: 0.2), value: hovered)
            .onHover { hovered = $0 }
            .cursor(.pointingHand)
    }
}

struct GeneralTab: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        TwoColumns {
            VStack(alignment: .leading, spacing: 12) {
                SettingsSection(title: "Appearance") { AccentRow() }
                SettingsSection(title: "Window") {
                    SToggleRow(label: "Always on top", description: "Keep Lumen above Roblox",
                        value: Binding(get: { state.settings.onTop }, set: { state.settings.onTop = $0; state.save() }))
                }
            }
        } right: {
            VStack(alignment: .leading, spacing: 12) {
                SettingsSection(title: "Injection") {
                    SToggleRow(label: "Auto inject", description: "Attach to new Roblox windows",
                        value: Binding(get: { state.settings.autoAttach }, set: { state.settings.autoAttach = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Launch Roblox", description: "Open Roblox when Lumen opens",
                        value: Binding(get: { state.settings.launchRoblox }, set: { state.settings.launchRoblox = $0; state.save() }))
                }
                SettingsSection(title: "Folders") {
                    FolderRow(label: "Workspace", description: "Files your scripts write", folder: "workspace")
                    SRowDivider()
                    FolderRow(label: "Autoexec", description: "Scripts that run on inject", folder: "autoexec")
                }
            }
        }
    }
}

struct EditorTab: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        TwoColumns {
            VStack(alignment: .leading, spacing: 12) {
                SettingsSection(title: "Display") {
                    StepperRow(label: "Font size", description: "Code text size",
                        value: state.settings.fontSize, range: 10...24,
                        onStep: { state.settings.fontSize = $0; state.save() })
                    SRowDivider()
                    SToggleRow(label: "Minimap", description: "Code overview on the right",
                        value: Binding(get: { state.settings.minimap }, set: { state.settings.minimap = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Line numbers", description: "Number each line",
                        value: Binding(get: { state.settings.lineNumbers }, set: { state.settings.lineNumbers = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Word wrap", description: "Wrap long lines",
                        value: Binding(get: { state.settings.wordWrap }, set: { state.settings.wordWrap = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Font ligatures", description: "Join symbols such as ~=",
                        value: Binding(get: { state.settings.ligatures }, set: { state.settings.ligatures = $0; state.save() }))
                }
            }
        } right: {
            VStack(alignment: .leading, spacing: 12) {
                SettingsSection(title: "Typing") {
                    CycleRow(label: "Cursor", description: "Shape of the caret",
                        options: ["Line","Block","Underline"],
                        value: Binding(get: { state.settings.cursorStyle }, set: { state.settings.cursorStyle = $0; state.save() }))
                    SRowDivider()
                    CycleRow(label: "Blinking", description: "How the caret animates",
                        options: ["Smooth","Blink","Solid"],
                        value: Binding(get: { state.settings.cursorBlink }, set: { state.settings.cursorBlink = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Suggestions", description: "Complete words as you type",
                        value: Binding(get: { state.settings.suggestions }, set: { state.settings.suggestions = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Bracket colours", description: "Colour matching brackets",
                        value: Binding(get: { state.settings.bracketColors }, set: { state.settings.bracketColors = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Code folding", description: "Collapse blocks",
                        value: Binding(get: { state.settings.folding }, set: { state.settings.folding = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Smooth scrolling", description: "Animate scrolling",
                        value: Binding(get: { state.settings.smoothScroll }, set: { state.settings.smoothScroll = $0; state.save() }))
                }
            }
        }
    }
}

struct BehaviourTab: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        TwoColumns {
            VStack(alignment: .leading, spacing: 12) {
                SettingsSection(title: "Output") {
                    SToggleRow(label: "Show output", description: "The panel under the editor",
                        value: Binding(get: { !state.settings.hideOutput }, set: { state.settings.hideOutput = !$0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Open on new output", description: "Expand when lines arrive",
                        value: Binding(get: { state.settings.autoOpenOutput }, set: { state.settings.autoOpenOutput = $0; state.save() }))
                    SRowDivider()
                    StepperRow(label: "Max lines", description: "Oldest lines dropped",
                        value: state.settings.maxLines, range: 200...3000, step: 200,
                        onStep: { state.settings.maxLines = $0; state.save() })
                }
                SettingsSection(title: "Tabs") {
                    SToggleRow(label: "Remember scripts", description: "Reopen your tabs next time",
                        value: Binding(get: { state.settings.keepScript }, set: { state.settings.keepScript = $0; state.save() }))
                    SRowDivider()
                    SToggleRow(label: "Confirm closing tabs", description: "Click the × twice",
                        value: Binding(get: { state.settings.confirmClose }, set: { state.settings.confirmClose = $0; state.save() }))
                }
            }
        } right: {
            VStack(alignment: .leading, spacing: 12) {
                SettingsSection(title: "Notifications") {
                    SToggleRow(label: "Notifications", description: "Status messages in the header",
                        value: Binding(get: { state.settings.notices }, set: { state.settings.notices = $0; state.save() }))
                    SRowDivider()
                    StepperRow(label: "Duration", description: "Seconds on screen",
                        value: state.settings.noticeSeconds, range: 1...10,
                        onStep: { state.settings.noticeSeconds = $0; state.save() })
                }
                SettingsSection(title: "Keybinds") {
                    KeybindRow(label: "Execute",   description: "Run the open tab",  keys: "⌘↵")
                    SRowDivider()
                    KeybindRow(label: "New tab",   description: "Open a new tab",    keys: "⌘T")
                    SRowDivider()
                    KeybindRow(label: "Close tab", description: "Close current tab", keys: "⌘W")
                }
            }
        }
    }
}

struct ThemesTab: View {
    @EnvironmentObject var state: AppState
    @State private var previews: [String: NSImage] = [:]
    let columns = [GridItem(.adaptive(minimum: 230, maximum: 270), spacing: 12)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(LumenTheme.all) { theme in
                ThemeCard(theme: theme, preview: previews[theme.name])
                    .onTapGesture { state.setTheme(theme) }
                    .task { await loadPreview(theme) }
            }
        }
    }

    private func loadPreview(_ theme: LumenTheme) async {
        guard previews[theme.name] == nil, let url = URL(string: theme.hero) else { return }
        let cacheDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Lumen/cache")
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        let file = cacheDir.appendingPathComponent("hero-\(theme.name).jpg")
        if FileManager.default.fileExists(atPath: file.path),
           let img = NSImage(contentsOf: file) { previews[theme.name] = img; return }
        if let (data, _) = try? await URLSession.shared.data(from: url) {
            try? data.write(to: file, options: .atomic)
            if let img = NSImage(data: data) { previews[theme.name] = img }
        }
    }
}

struct ThemeCard: View {
    @EnvironmentObject var state: AppState
    let theme: LumenTheme
    let preview: NSImage?
    @State private var hovered = false
    var selected: Bool { state.theme == theme }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(theme.tint(value: 0.12))
                    .frame(height: 120)
                    .overlay(Group {
                        if let img = preview {
                            Image(nsImage: img).resizable().scaledToFill()
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    })
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(Color(hex: theme.accent).opacity(selected ? 1 : 0), lineWidth: 2))
                if selected {
                    Circle().fill(Color(hex: theme.accent)).frame(width: 18, height: 18)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .padding(10)
                }
            }
            Text(theme.name).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
            Text(theme.captions).font(.system(size: 11, weight: .medium)).foregroundStyle(Color(white: 1, opacity: 0.4))
        }
        .padding(4)
        .scaleEffect(hovered ? 1.02 : 1.0)
        .animation(.spring(duration: 0.2), value: hovered)
        .onHover { hovered = $0 }
        .cursor(.pointingHand)
    }
}

struct AccentRow: View {
    @EnvironmentObject var state: AppState
    let accents = ["", "#ffffff", "#ff3b9a", "#7b45ff", "#356ae6", "#3cf08a", "#ff7f24", "#ff453a"]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Accent").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
            HStack(spacing: 6) {
                ForEach(accents, id: \.self) { hex in
                    let col = Color(hex: hex.isEmpty ? state.theme.accent : hex)
                    let sel = state.settings.accent == hex
                    ZStack {
                        Circle().fill(col).frame(width: 24, height: 24)
                        if sel {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(nsLuminance(col) > 0.5 ? Color.black : Color.white)
                        }
                    }
                    .scaleEffect(sel ? 1.1 : 1.0)
                    .animation(.spring(duration: 0.2), value: sel)
                    .onTapGesture { state.settings.accent = hex; state.save() }
                    .cursor(.pointingHand)
                }
            }
        }
        .padding(.vertical, 10)
    }

    private func nsLuminance(_ c: Color) -> Double {
        let ns = NSColor(c).usingColorSpace(.sRGB) ?? NSColor(c)
        return Double(ns.redComponent)*0.299 + Double(ns.greenComponent)*0.587 + Double(ns.blueComponent)*0.114
    }
}

struct SettingsSection<Content: View>: View {
    @EnvironmentObject var state: AppState
    let title: String
    let content: () -> Content
    @State private var expanded = true
    init(title: String, @ViewBuilder content: @escaping () -> Content) { self.title = title; self.content = content }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color(white: 1, opacity: 0.35))
                    .kerning(0.5)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(white: 1, opacity: 0.3))
                    .rotationEffect(.degrees(expanded ? 0 : -90))
                    .animation(.easeInOut(duration: 0.2), value: expanded)
            }
            .contentShape(Rectangle())
            .onTapGesture { withAnimation { expanded.toggle() } }
            .padding(.bottom, 6)

            if expanded {
                VStack(spacing: 0) { content() }
                    .background(state.theme.tint(value: 0.075, alpha: 0.94),
                                in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .stroke(state.theme.tint(value: 0.8, alpha: 0.14), lineWidth: 1))
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

struct SToggleRow: View {
    @EnvironmentObject var state: AppState
    let label: String; let description: String; @Binding var value: Bool
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                Text(description).font(.system(size: 11, weight: .medium)).foregroundStyle(Color(white: 1, opacity: 0.4))
            }
            Spacer()
            LumenToggle(isOn: $value)
        }
        .padding(.horizontal, 14).frame(minHeight: 52)
    }
}

struct StepperRow: View {
    @EnvironmentObject var state: AppState
    let label: String; let description: String; let value: Int
    let range: ClosedRange<Int>; var step: Int = 1; let onStep: (Int) -> Void
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                Text(description).font(.system(size: 11, weight: .medium)).foregroundStyle(Color(white: 1, opacity: 0.4))
            }
            Spacer()
            HStack(spacing: 0) {
                sBtn("minus") { onStep(max(range.lowerBound, value - step)) }
                Text("\(value)").font(.system(size: 12.5, weight: .semibold)).foregroundStyle(.white).frame(minWidth: 36)
                sBtn("plus") { onStep(min(range.upperBound, value + step)) }
            }
            .background(state.theme.tint(value: 0.17, alpha: 0.78), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1))
        }
        .padding(.horizontal, 14).frame(minHeight: 52)
    }
    @ViewBuilder private func sBtn(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(white: 1, opacity: 0.6)).frame(width: 30, height: 28) }.buttonStyle(.plain).cursor(.pointingHand)
    }
}

struct CycleRow: View {
    @EnvironmentObject var state: AppState
    let label: String; let description: String; let options: [String]; @Binding var value: String
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                Text(description).font(.system(size: 11, weight: .medium)).foregroundStyle(Color(white: 1, opacity: 0.4))
            }
            Spacer()
            HStack(spacing: 0) {
                cBtn("chevron.left") { let i = ((options.firstIndex(of: value) ?? 0) - 1 + options.count) % options.count; value = options[i] }
                Text(value).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white).frame(minWidth: 70)
                cBtn("chevron.right") { let i = ((options.firstIndex(of: value) ?? 0) + 1) % options.count; value = options[i] }
            }
            .background(state.theme.tint(value: 0.17, alpha: 0.78), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1))
        }
        .padding(.horizontal, 14).frame(minHeight: 52)
    }
    @ViewBuilder private func cBtn(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.system(size: 10, weight: .semibold)).foregroundStyle(Color(white: 1, opacity: 0.6)).frame(width: 30, height: 28) }.buttonStyle(.plain).cursor(.pointingHand)
    }
}

struct KeybindRow: View {
    let label: String; let description: String; let keys: String
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                Text(description).font(.system(size: 11, weight: .medium)).foregroundStyle(Color(white: 1, opacity: 0.4))
            }
            Spacer()
            Text(keys).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 10).frame(height: 26)
                .background(Color(white: 1, opacity: 0.08), in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.white.opacity(0.12), lineWidth: 1))
        }
        .padding(.horizontal, 14).frame(minHeight: 52)
    }
}

struct FolderRow: View {
    let label: String; let description: String; let folder: String
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                Text(description).font(.system(size: 11, weight: .medium)).foregroundStyle(Color(white: 1, opacity: 0.4))
            }
            Spacer()
            Button("Open") {
                let p = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Lumen/\(folder)")
                try? FileManager.default.createDirectory(at: p, withIntermediateDirectories: true)
                NSWorkspace.shared.open(p)
            }
            .buttonStyle(LumenOutlineButtonStyle())
            .cursor(.pointingHand)
        }
        .padding(.horizontal, 14).frame(minHeight: 52)
    }
}

struct SRowDivider: View {
    var body: some View { Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1).padding(.horizontal, 14) }
}

struct TwoColumns<L: View, R: View>: View {
    let left: L; let right: R
    init(@ViewBuilder _ l: () -> L, @ViewBuilder right r: () -> R) { left = l(); right = r() }
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            left.frame(maxWidth: .infinity, alignment: .topLeading)
            right.frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}

struct LumenOutlineButtonStyle: ButtonStyle {
    @EnvironmentObject var state: AppState
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color.white.opacity(0.7))
            .padding(.horizontal, 14).frame(height: 28)
            .background(configuration.isPressed ? state.theme.tint(value: 0.14, alpha: 0.6) : state.theme.tint(value: 0.09, alpha: 0.5),
                        in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.12), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
    }
}
