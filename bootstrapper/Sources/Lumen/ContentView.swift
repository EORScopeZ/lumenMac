import SwiftUI

enum LumenPage: Int, CaseIterable {
    case home, editor, scripts, settings

    var label: String {
        switch self {
        case .home:     return "Home"
        case .editor:   return "Editor"
        case .scripts:  return "Scripts"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .home:     return "house.fill"
        case .editor:   return "chevron.left.forwardslash.chevron.right"
        case .scripts:  return "doc.text.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {
    @StateObject private var state = AppState.shared
    @StateObject private var injector = Injector()
    @StateObject private var socket = SocketClient()

    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                SidebarView(injector: injector)
                    .frame(width: 88)

                Group {
                    switch state.page {
                    case .home:     HomeView(injector: injector, socket: socket)
                    case .editor:   EditorView(socket: socket)
                    case .scripts:  ScriptsView(socket: socket)
                    case .settings: SettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            // Toast
            if state.toastVisible {
                VStack {
                    HStack {
                        Spacer().frame(width: 100)
                        Text(state.toast)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.15), lineWidth: 1))
                            .transition(.opacity.combined(with: .scale(scale: 0.9)))
                        Spacer()
                    }
                    .padding(.top, 10)
                    .padding(.leading, 8)
                    Spacer()
                }
                .animation(.easeInOut(duration: 0.2), value: state.toastVisible)
                .zIndex(100)
            }
        }
        .background(themeBase)
        .ignoresSafeArea()
        .frame(minWidth: 900, minHeight: 580)
        .animation(.easeInOut(duration: 0.28), value: state.page)
        .onAppear {
            if injector.state == .idle {
                // nothing
            }
        }
    }

    private var themeBase: some View {
        state.theme.tint(value: 0.055)
            .ignoresSafeArea()
    }
}

// MARK: – Sidebar

struct SidebarView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var injector: Injector

    var body: some View {
        ZStack(alignment: .top) {
            // Background
            state.theme.tint(value: 0.06, alpha: 0.86)
                .ignoresSafeArea()
            Rectangle()
                .fill(.white.opacity(0.06))
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Logo
                Image(systemName: "sparkle")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 30, height: 30)
                    .foregroundStyle(Color(hex: state.theme.accent))
                    .padding(.top, 24)
                    .padding(.bottom, 20)

                // Nav items
                ForEach(LumenPage.allCases, id: \.rawValue) { page in
                    NavItem(page: page, selected: state.page == page)
                        .onTapGesture { withAnimation(.spring(duration: 0.38)) { state.page = page } }
                }

                Spacer()

                // Inject status dot
                Circle()
                    .fill(injector.state == .injected ? Color.green : Color(hex: state.theme.accent).opacity(0.4))
                    .frame(width: 8, height: 8)
                    .padding(.bottom, 20)
                    .animation(.easeInOut, value: injector.state == .injected)
            }
        }
        .frame(width: 88)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(state.theme.tint(value: 0.8, alpha: 0.14))
                .frame(width: 1)
        }
    }
}

struct NavItem: View {
    @EnvironmentObject var state: AppState
    let page: LumenPage
    let selected: Bool
    @State private var hovered = false

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: page.icon)
                .font(.system(size: 20, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? .white : Color(white: 1, opacity: 0.4))
            Text(page.label)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(selected ? .white : Color(white: 1, opacity: 0.4))
        }
        .frame(width: 72, height: 52)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(selected ? state.theme.tint(value: 0.17, alpha: 0.78) : (hovered ? state.theme.tint(value: 0.1, alpha: 0.4) : .clear))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(selected ? Color.white.opacity(0.12) : .clear, lineWidth: 1)
                )
        )
        .scaleEffect(hovered && !selected ? 1.04 : 1.0)
        .animation(.spring(duration: 0.22), value: hovered)
        .onHover { hovered = $0 }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .cursor(.pointingHand)
    }
}
