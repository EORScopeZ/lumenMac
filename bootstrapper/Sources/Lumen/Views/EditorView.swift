import SwiftUI
import WebKit

@MainActor
final class EditorBridge: NSObject, ObservableObject, WKScriptMessageHandler {
    weak var webView: WKWebView?
    var onExecute: ((String) -> Void)?
    var onInject: (() -> Void)?
    var onStateChange: (([ScriptTab], Int) -> Void)?

    func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let type = body["type"] as? String else { return }
        switch type {
        case "ready":       sendInit()
        case "execute":     if let code = body["code"] as? String { onExecute?(code) }
        case "inject":      onInject?()
        case "state":
            guard let rawTabs = body["tabs"] as? [[String: Any]],
                  let active = body["active"] as? Int else { break }
            let tabs = rawTabs.compactMap { d -> ScriptTab? in
                guard let name = d["name"] as? String, let text = d["text"] as? String else { return nil }
                return ScriptTab(name: name, text: text)
            }
            onStateChange?(tabs, active)
        case "open":        openFile()
        case "save":
            if let name = body["name"] as? String, let code = body["code"] as? String { saveFile(name: name, code: code) }
        default: break
        }
    }

    func sendInit() {
        let s = AppState.shared.settings
        let tabs = s.tabs.map { ["name": $0.name, "text": $0.text] }
        post(["type": "init", "tabs": tabs, "active": s.activeTab,
              "theme": webTheme(), "prefs": webPrefs()])
    }

    func sendTheme() { post(["type": "theme", "theme": webTheme()]) }
    func sendPrefs() { post(["type": "prefs", "prefs": webPrefs()]) }
    func sendStatus(_ on: Bool) { post(["type": "status", "attached": on]) }

    func post(_ msg: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: msg),
              let json = String(data: data, encoding: .utf8) else { return }
        webView?.evaluateJavaScript("window.lumenMessage(\(json))", completionHandler: nil)
    }

    private func webTheme() -> [String: Any] {
        let t = AppState.shared.theme
        let s = AppState.shared.settings
        func hexStr(_ c: Color) -> String {
            let ns = NSColor(c).usingColorSpace(.sRGB) ?? NSColor(c)
            return String(format: "#%02x%02x%02x",
                Int((ns.redComponent   * 255).rounded()),
                Int((ns.greenComponent * 255).rounded()),
                Int((ns.blueComponent  * 255).rounded()))
        }
        let accent = t.accentColor(override: s.accent)
        return [
            "accent":  hexStr(accent), "ink": t.ink,
            "dim":     hexStr(t.tint(value: 0.6)),
            "base":    hexStr(t.tint(value: 0.055)),
            "plate":   hexStr(t.tint(value: 0.07, alpha: 0.66)),
            "hi":      hexStr(t.tint(value: 0.18, alpha: 0.8)),
            "edge":    hexStr(t.tint(value: 0.8, alpha: 0.14)),
            "key":     t.greeting[2], "str": t.greeting[0],
            "comment": hexStr(t.tint(value: 0.45)),
        ]
    }

    private func webPrefs() -> [String: Any] {
        let s = AppState.shared.settings
        return [
            "fontSize": s.fontSize, "minimap": s.minimap, "lineNumbers": s.lineNumbers,
            "wordWrap": s.wordWrap, "ligatures": s.ligatures, "smoothScroll": s.smoothScroll,
            "stickyScroll": s.stickyScroll, "folding": s.folding, "bracketColors": s.bracketColors,
            "whitespace": s.whitespace, "cursorStyle": s.cursorStyle, "cursorBlink": s.cursorBlink,
            "suggestions": s.suggestions, "hideOutput": s.hideOutput,
        ]
    }

    private func openFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.plainText]
        panel.canChooseFiles = true; panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url,
           let text = try? String(contentsOf: url, encoding: .utf8) {
            post(["type": "open", "name": url.lastPathComponent, "text": text])
        }
    }

    private func saveFile(name: String, code: String) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        if panel.runModal() == .OK, let url = panel.url {
            try? code.write(to: url, atomically: true, encoding: .utf8)
            AppState.shared.showToast("Saved \(url.lastPathComponent)")
        }
    }
}

struct EditorView: View {
    @EnvironmentObject var state: AppState
    @ObservedObject var socket: SocketClient
    @StateObject private var bridge = EditorBridge()
    @StateObject private var injector = Injector()

    var body: some View {
        WebEditorRepresentable(bridge: bridge)
            .ignoresSafeArea()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(hex: "#0d080d"))
            .onAppear {
                bridge.onExecute = { code in socket.execute(code) }
                bridge.onInject  = { injector.launchAndInject() }
                bridge.onStateChange = { tabs, active in
                    state.settings.tabs = tabs
                    state.settings.activeTab = active
                    state.save()
                }
            }
            .onChange(of: state.theme)           { _ in bridge.sendTheme() }
            .onChange(of: state.settings.fontSize) { _ in bridge.sendPrefs() }
    }
}

struct WebEditorRepresentable: NSViewRepresentable {
    let bridge: EditorBridge

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(bridge, name: "lumen")
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.setValue(false, forKey: "drawsBackground")
        bridge.webView = wv

        if let url = editorHTMLURL() {
            wv.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return wv
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    private func editorHTMLURL() -> URL? {
        // Bundle.module works with SPM resources
        if let u = Bundle.module.url(forResource: "editor", withExtension: "html") { return u }
        // Fallback: Resources/ beside the executable
        let exe = Bundle.main.bundleURL
        for rel in ["Resources/editor.html", "../Resources/editor.html"] {
            let u = exe.appendingPathComponent(rel)
            if FileManager.default.fileExists(atPath: u.path) { return u }
        }
        return nil
    }
}
