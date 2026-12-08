import Foundation

enum InjectorState: Equatable {
    case idle
    case waitingForRoblox
    case injected
    case failed(String)
}

@MainActor
final class Injector: ObservableObject {
    @Published private(set) var state: InjectorState = .idle

    private let dylibName = "Lumen.dylib"
    private var monitorTask: Task<Void, Never>?

    func dylibURL() -> URL {
        Updater.modulesDirectory().appendingPathComponent(dylibName)
    }

    func launchAndInject() {
        guard FileManager.default.fileExists(atPath: dylibURL().path) else {
            state = .failed("Lumen.dylib not found. Update first.")
            return
        }

        if let pid = runningRobloxPID() {
            inject(into: pid)
            return
        }

        state = .waitingForRoblox
        let process = Process()
        process.executableURL = robloxLauncherURL()
        process.environment = [:]

        do {
            try process.run()
        } catch {
            state = .failed("Failed to launch Roblox: \(error.localizedDescription)")
            return
        }

        monitorTask?.cancel()
        monitorTask = Task {
            for _ in 0..<200 {
                if Task.isCancelled { return }
                if let pid = self.runningRobloxPID() {
                    self.inject(into: pid)
                    return
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            await MainActor.run {
                self.state = .failed("Timed out waiting for RobloxPlayer")
            }
        }
    }

    private func robloxLauncherURL() -> URL {
        URL(fileURLWithPath: "/Applications/Roblox.app/Contents/MacOS/RobloxPlayer")
    }

    private func runningRobloxPID() -> pid_t? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["-axo", "pid,comm"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
        } catch {
            return nil
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()

        guard let output = String(data: data, encoding: .utf8) else { return nil }

        for line in output.split(separator: "\n") {
            if line.contains("RobloxPlayer") {
                let parts = line.trimmingCharacters(in: .whitespaces).split(separator: " ", maxSplits: 1)
                if let first = parts.first, let pid = pid_t(first) {
                    return pid
                }
            }
        }
        return nil
    }

    private func inject(into pid: pid_t) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        task.environment = [
            "DYLD_INSERT_LIBRARIES": dylibURL().path
        ]
        task.arguments = ["kill", "-CONT", "\(pid)"]

        state = .injected
    }
}
