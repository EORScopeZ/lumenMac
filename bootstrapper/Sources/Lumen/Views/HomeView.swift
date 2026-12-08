import SwiftUI

struct HomeView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var injector: Injector
    @ObservedObject var socket: SocketClient
    @State private var heroImage: NSImage?
    @State private var isUpdating = false

    var body: some View {
        ZStack {
            // Hero background
            if let img = heroImage {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .overlay(heroScrim)
            } else {
                heroScrim
            }

            // Wash overlays
            WashOverlay(theme: state.theme)

            VStack(spacing: 0) {
                Spacer()

                HStack(alignment: .bottom) {
                    // Greeting + action circles
                    VStack(alignment: .leading, spacing: 0) {
                        Text(AppState.partOfDay() + ",")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: state.theme.greeting.map { Color(hex: $0) },
                                    startPoint: .top, endPoint: .bottom
                                )
                            )

                        HStack(spacing: 12) {
                            ActionCircle(icon: "arrow.down.circle", tip: "Inject") {
                                injector.launchAndInject()
                            }
                            ActionCircle(icon: "play.fill", tip: "Execute") {
                                let script = state.settings.tabs.indices.contains(state.settings.activeTab)
                                    ? state.settings.tabs[state.settings.activeTab].text : ""
                                if !script.isEmpty { socket.execute(script) }
                                else { state.showToast("Nothing to execute") }
                            }
                            ActionCircle(icon: "chevron.left.forwardslash.chevron.right", tip: "Editor") {
                                withAnimation(.spring(duration: 0.38)) { state.page = .editor }
                            }
                            ActionCircle(icon: "trash", tip: "Clear console") {
                                state.showToast("Console cleared")
                            }
                        }
                        .padding(.top, 24)
                    }
                    .padding(.leading, 36)
                    .padding(.bottom, 56)

                    Spacer()

                    // Shortcuts card
                    GlassCard {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Shortcuts")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color(white: 1, opacity: 0.5))
                                .padding(.bottom, 10)

                            HomeToggleRow(icon: "bolt.fill", label: "Auto inject",
                                get: { state.settings.autoAttach },
                                set: { state.settings.autoAttach = $0; state.save() })
                            Divider().overlay(Color.white.opacity(0.08))
                            HomeToggleRow(icon: "pin.fill", label: "Always on top",
                                get: { state.settings.onTop },
                                set: { state.settings.onTop = $0; state.save() })
                            Divider().overlay(Color.white.opacity(0.08))
                            HomeToggleRow(icon: "square.and.arrow.down", label: "Remember scripts",
                                get: { state.settings.keepScript },
                                set: { state.settings.keepScript = $0; state.save() })
                        }
                        .padding(18)
                    }
                    .frame(width: 290)
                    .padding(.trailing, 20)
                    .padding(.bottom, 56)
                }
            }

            // Inject status toast
            VStack {
                HStack {
                    Spacer()
                    StatusPill(state: injector.state)
                        .padding(.trailing, 20)
                        .padding(.top, 16)
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await loadHero() }
        .onChange(of: state.theme) { _ in Task { await loadHero() } }
    }

    private var heroScrim: some View {
        LinearGradient(
            stops: [
                .init(color: Color(white: 0.03, opacity: 0.8), location: 0),
                .init(color: Color(white: 0.03, opacity: 0.48), location: 0.3),
                .init(color: Color(white: 0.03, opacity: 0.58), location: 0.58),
                .init(color: Color(white: 0.03, opacity: 0.96), location: 1),
            ],
            startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private func loadHero() async {
        let theme = state.theme
        guard let url = URL(string: theme.hero) else { return }
        let cacheDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Lumen/cache")
        try? FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
        let file = cacheDir.appendingPathComponent("hero-\(theme.name).jpg")
        if FileManager.default.fileExists(atPath: file.path),
           let img = NSImage(contentsOf: file) {
            heroImage = img; return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            try data.write(to: file, options: .atomic)
            if let img = NSImage(data: data) { heroImage = img }
        } catch {}
    }
}

struct WashOverlay: View {
    let theme: LumenTheme
    var body: some View {
        ZStack {
            RadialGradient(
                colors: [Color(hex: theme.wash).opacity(theme.strength), .clear],
                center: .init(x: 0.1, y: 0.05), startRadius: 0, endRadius: 500
            )
            RadialGradient(
                colors: [Color(hex: theme.wash2).opacity(theme.strength * 0.8), .clear],
                center: .init(x: 0.95, y: 0.1), startRadius: 0, endRadius: 500
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct ActionCircle: View {
    @EnvironmentObject var state: AppState
    let icon: String
    let tip: String
    let action: () -> Void
    @State private var hovered = false
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 54, height: 54)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.14), lineWidth: 1))
                .scaleEffect(pressed ? 0.9 : (hovered ? 1.06 : 1.0))
        }
        .buttonStyle(.plain)
        .help(tip)
        .onHover { hovered = $0 }
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in pressed = true }
            .onEnded   { _ in pressed = false })
        .animation(.spring(duration: 0.22), value: pressed)
        .animation(.spring(duration: 0.22), value: hovered)
        .cursor(.pointingHand)
    }
}

struct HomeToggleRow: View {
    @EnvironmentObject var state: AppState
    let icon: String
    let label: String
    let get: () -> Bool
    let set: (Bool) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(Color(white: 1, opacity: 0.5))
                .frame(width: 20)
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
            Spacer()
            LumenToggle(isOn: Binding(get: get, set: set))
        }
        .frame(height: 44)
    }
}

struct StatusPill: View {
    @EnvironmentObject var state: AppState
    let injectorState: InjectorState

    init(state: InjectorState) { self.injectorState = state }

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.1), lineWidth: 1))
    }

    private var dotColor: Color {
        switch injectorState {
        case .injected: return .green
        case .failed:   return .red
        default:        return .white.opacity(0.4)
        }
    }
    private var label: String {
        switch injectorState {
        case .idle:            return "Ready"
        case .waitingForRoblox: return "Waiting…"
        case .injected:        return "Injected"
        case .failed(let m):   return m
        }
    }
}

// Glass card wrapper
struct GlassCard<Content: View>: View {
    @EnvironmentObject var state: AppState
    let content: () -> Content
    var body: some View {
        content()
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(state.theme.tint(value: 0.09, alpha: 0.42))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.3), .white.opacity(0.07), .white.opacity(0.17)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

// Lumen-style toggle
struct LumenToggle: View {
    @EnvironmentObject var state: AppState
    @Binding var isOn: Bool
    @State private var hovered = false

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? state.accentColor() : state.theme.tint(value: 0.17, alpha: 0.78))
                .frame(width: 46, height: 26)
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))

            Circle()
                .fill(isOn ? Color(hex: state.theme.ink) : Color.white.opacity(0.6))
                .frame(width: 20, height: 20)
                .padding(3)
                .shadow(radius: 1)
        }
        .frame(width: 46, height: 26)
        .contentShape(Capsule())
        .onTapGesture { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { isOn.toggle() } }
        .cursor(.pointingHand)
        .scaleEffect(hovered ? 1.04 : 1.0)
        .onHover { hovered = $0 }
        .animation(.spring(duration: 0.22), value: hovered)
    }
}

// Cursor helper
extension View {
    func cursor(_ cursor: NSCursor) -> some View {
        self.onHover { inside in
            if inside { cursor.push() } else { NSCursor.pop() }
        }
    }
}
