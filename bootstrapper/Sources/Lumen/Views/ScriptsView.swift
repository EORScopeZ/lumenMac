import SwiftUI

struct BloxScript: Identifiable {
    let id = UUID()
    let slug: String
    let title: String
    let game: String
    let imageURL: String
    let verified: Bool
    let hasKey: Bool
    let isPatched: Bool
    let views: Int
    var cachedSource: String?
}

struct ScriptsView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var socket: SocketClient

    @State private var scripts: [BloxScript] = []
    @State private var filter: Int = 0  // 0=Trending 1=Latest 2=Verified 3=No key
    @State private var searchText: String = ""
    @State private var page: Int = 1
    @State private var totalPages: Int = 1
    @State private var statusText: String = "Loading..."
    @State private var isLoading = false
    @State private var requestSeq = 0

    private let filters = ["Trending", "Latest", "Verified", "No key"]

    var body: some View {
        VStack(spacing: 0) {
            // Filter bar
            HStack(spacing: 6) {
                ForEach(0..<filters.count, id: \.self) { i in
                    FilterPill(label: filters[i], selected: filter == i)
                        .onTapGesture { filter = i; page = 1; searchText = ""; Task { await browse() } }
                }
                Spacer()
                // Search
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(white: 1, opacity: 0.4))
                    TextField("Search...", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white)
                        .frame(width: 150)
                        .onSubmit { page = 1; Task { await browse() } }
                }
                .padding(.horizontal, 12).frame(height: 32)
                .background(state.theme.tint(value: 0.09, alpha: 0.5), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1))
            }
            .padding(.horizontal, 32)
            .padding(.top, 16)
            .padding(.bottom, 10)

            // Grid
            if isLoading {
                Spacer()
                ProgressView().tint(state.accentColor())
                Spacer()
            } else if scripts.isEmpty {
                Spacer()
                Text(statusText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(white: 1, opacity: 0.4))
                Spacer()
            } else {
                ScrollView {
                    let cols = [GridItem(.adaptive(minimum: 240, maximum: 270), spacing: 10)]
                    LazyVGrid(columns: cols, spacing: 10) {
                        ForEach(scripts) { script in
                            ScriptCard(script: script, socket: socket)
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 10)
                }
            }

            // Pager
            if totalPages > 1 {
                HStack(spacing: 8) {
                    Spacer()
                    Text("Page \(page) of \(totalPages)")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color(white: 1, opacity: 0.4))
                    Button("Back")  { if page > 1          { page -= 1; Task { await browse() } } }
                        .buttonStyle(LumenOutlineButtonStyle())
                    Button("Next")  { if page < totalPages  { page += 1; Task { await browse() } } }
                        .buttonStyle(LumenOutlineButtonStyle())
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await browse() }
    }

    private func browse() async {
        let seq = requestSeq + 1; requestSeq = seq
        isLoading = true; scripts = []
        let q = searchText.trimmingCharacters(in: .whitespaces)
        let filterParam = filter == 2 ? "&verified=1" : filter == 3 ? "&key=0" : ""
        let path: String
        if !q.isEmpty {
            path = "/api/script/search?q=\(q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? q)&max=18&page=\(page)\(filterParam)"
        } else if filter == 0 {
            path = "/api/script/trending"
        } else {
            path = "/api/script/fetch?max=18&page=\(page)\(filterParam)"
        }
        do {
            let url = URL(string: "https://scriptblox.com" + path)!
            var req = URLRequest(url: url)
            req.setValue("Lumen/1.0", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await URLSession.shared.data(for: req)
            if seq != requestSeq { isLoading = false; return }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let result = json["result"] as? [String: Any],
               let arr = result["scripts"] as? [[String: Any]] {
                totalPages = result["totalPages"] as? Int ?? 1
                scripts = arr.compactMap { parseScript($0) }
                statusText = scripts.isEmpty ? "No scripts found" : ""
            }
        } catch {
            if seq == requestSeq { statusText = "Could not reach ScriptBlox" }
        }
        isLoading = false
    }

    private func parseScript(_ d: [String: Any]) -> BloxScript? {
        let slug  = d["slug"] as? String ?? ""
        let title = d["title"] as? String ?? "Untitled"
        let game  = (d["game"] as? [String: Any])?["name"] as? String ?? ""
        var imageURL = d["image"] as? String ?? ""
        if imageURL.isEmpty { imageURL = (d["game"] as? [String: Any])?["imageUrl"] as? String ?? "" }
        if imageURL.hasPrefix("/") { imageURL = "https://scriptblox.com" + imageURL }
        return BloxScript(
            slug: slug, title: title, game: game, imageURL: imageURL,
            verified: d["verified"] as? Bool ?? false,
            hasKey: d["key"] as? Bool ?? false,
            isPatched: d["isPatched"] as? Bool ?? false,
            views: d["views"] as? Int ?? 0,
            cachedSource: d["script"] as? String
        )
    }
}

struct FilterPill: View {
    @EnvironmentObject var state: AppState
    let label: String; let selected: Bool
    @State private var hovered = false
    var body: some View {
        Text(label)
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(selected ? .white : Color(white: 1, opacity: 0.45))
            .padding(.horizontal, 14).frame(height: 32)
            .background(
                Capsule()
                    .fill(selected ? state.theme.tint(value: 0.17, alpha: 0.78) : (hovered ? state.theme.tint(value: 0.1, alpha: 0.4) : state.theme.tint(value: 0.09, alpha: 0.5)))
                    .overlay(Capsule().stroke(selected ? state.accentColor().opacity(0.5) : Color.white.opacity(0.08), lineWidth: 1))
            )
            .scaleEffect(hovered && !selected ? 1.03 : 1.0)
            .onHover { hovered = $0 }
            .cursor(.pointingHand)
            .animation(.spring(duration: 0.2), value: hovered)
    }
}

struct ScriptCard: View {
    @EnvironmentObject var state: AppState
    let script: BloxScript
    let socket: SocketClient
    @State private var preview: NSImage?
    @State private var source: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(state.theme.tint(value: 0.17, alpha: 0.78))
                if let img = preview {
                    Image(nsImage: img).resizable().scaledToFill()
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            .frame(height: 100)

            VStack(alignment: .leading, spacing: 2) {
                Text(script.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.top, 8)

                Text(script.game)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(white: 1, opacity: 0.4))
                    .lineLimit(1)

                // Tags
                let tags = buildTags()
                if !tags.isEmpty {
                    Text(tags)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(state.accentColor())
                        .padding(.top, 4)
                }

                HStack(spacing: 6) {
                    Button("Execute") { Task { await runScript(open: false) } }
                        .buttonStyle(LumenPrimaryButtonStyle())
                    Button("View") { Task { await runScript(open: true) } }
                        .buttonStyle(LumenOutlineButtonStyle())
                }
                .padding(.top, 8)
                .padding(.bottom, 4)
            }
            .padding(.horizontal, 10)
        }
        .background(state.theme.tint(value: 0.075, alpha: 0.94), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.07), lineWidth: 1))
        .task { await loadPreview() }
    }

    private func buildTags() -> String {
        var t: [String] = []
        if script.verified  { t.append("Verified") }
        if script.hasKey    { t.append("Key") }
        if script.isPatched { t.append("Patched") }
        if script.views > 0 { t.append("\(script.views) views") }
        return t.joined(separator: "  ·  ")
    }

    private func runScript(open: Bool) async {
        let code: String
        if let cached = script.cachedSource, !cached.isEmpty {
            code = cached
        } else {
            guard let url = URL(string: "https://scriptblox.com/api/script/\(script.slug)") else { return }
            var req = URLRequest(url: url)
            req.setValue("Lumen/1.0", forHTTPHeaderField: "User-Agent")
            guard let (data, _) = try? await URLSession.shared.data(for: req),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let scriptObj = json["script"] as? [String: Any],
                  let sc = scriptObj["script"] as? String else {
                state.showToast("Could not load script"); return
            }
            code = sc
        }
        if open {
            AppState.shared.settings.tabs.append(ScriptTab(name: script.title, text: code))
            AppState.shared.settings.activeTab = AppState.shared.settings.tabs.count - 1
            AppState.shared.save()
            withAnimation { AppState.shared.page = .editor }
        } else {
            socket.execute(code)
        }
    }

    private func loadPreview() async {
        guard preview == nil, let url = URL(string: script.imageURL) else { return }
        if let (data, _) = try? await URLSession.shared.data(from: url),
           let img = NSImage(data: data) { preview = img }
    }
}

struct LumenPrimaryButtonStyle: ButtonStyle {
    @EnvironmentObject var state: AppState
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color(hex: state.theme.ink))
            .padding(.horizontal, 14).frame(height: 28)
            .background(configuration.isPressed ? state.accentColor().opacity(0.8) : state.accentColor(),
                        in: RoundedRectangle(cornerRadius: 14))
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
    }
}
