import Foundation
import Network
import Compression

@MainActor
final class SocketClient: ObservableObject {
    @Published var lastError: String?

    private let key = "LumenScript"
    private let ports: [UInt16] = [8392, 8393, 8394, 8395, 8396, 8397]

    func execute(_ script: String) {
        guard let payload = compress(key + script) else {
            lastError = "Failed to compress script"
            return
        }

        Task.detached { [ports] in
            for port in ports {
                if await Self.send(payload, port: port) {
                    return
                }
            }
            await MainActor.run {
                self.lastError = "Could not reach injected dylib"
            }
        }
    }

    private static func send(_ data: Data, port: UInt16) async -> Bool {
        await withCheckedContinuation { continuation in
            let connection = NWConnection(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!, using: .tcp)
            var resumed = false

            func finish(_ success: Bool) {
                if !resumed {
                    resumed = true
                    connection.cancel()
                    continuation.resume(returning: success)
                }
            }

            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    connection.send(content: data, completion: .contentProcessed { error in
                        finish(error == nil)
                    })
                case .failed, .cancelled:
                    finish(false)
                default:
                    break
                }
            }

            connection.start(queue: .global())

            DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
                finish(false)
            }
        }
    }

    private func compress(_ string: String) -> Data? {
        guard let sourceData = string.data(using: .utf8) else { return nil }

        var sourceBuffer = [UInt8](sourceData)
        let destinationBufferSize = sourceData.count + 128
        var destinationBuffer = [UInt8](repeating: 0, count: destinationBufferSize)

        let compressedSize = compression_encode_buffer(
            &destinationBuffer, destinationBufferSize,
            &sourceBuffer, sourceData.count,
            nil, COMPRESSION_ZLIB
        )

        guard compressedSize > 0 else { return nil }
        return Data(destinationBuffer.prefix(compressedSize))
    }
}
