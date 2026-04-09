import Foundation
import Network

actor CallbackServer {
    private var listener: NWListener?
    private var continuation: CheckedContinuation<String, Error>?
    private let port: UInt16 = 8391

    func waitForCallback() async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            do {
                let params = NWParameters.tcp
                let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port)!)
                self.listener = listener

                listener.newConnectionHandler = { [weak self] connection in
                    Task { await self?.handleConnection(connection) }
                }
                listener.stateUpdateHandler = { state in
                    if case .failed(let error) = state {
                        continuation.resume(throwing: error)
                    }
                }
                listener.start(queue: .global())
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .global())
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, _, _ in
            Task { await self?.processRequest(data: data, connection: connection) }
        }
    }

    private func processRequest(data: Data?, connection: NWConnection) {
        guard let data = data,
              let request = String(data: data, encoding: .utf8),
              let codeLine = request.split(separator: "\r\n").first,
              let path = codeLine.split(separator: " ").dropFirst().first,
              let components = URLComponents(string: String(path)),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value
        else {
            sendResponse(connection: connection, body: "Error: no authorization code received.")
            continuation?.resume(throwing: CallbackError.noCode)
            continuation = nil
            stop()
            return
        }

        let html = """
        <html><body style="font-family:system-ui;text-align:center;padding:60px;">
        <h2>SpotifyBar</h2><p>Authorization successful! You can close this tab.</p>
        </body></html>
        """
        sendResponse(connection: connection, body: html)
        continuation?.resume(returning: code)
        continuation = nil
        stop()
    }

    private func sendResponse(connection: NWConnection, body: String) {
        let response = "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nConnection: close\r\n\r\n\(body)"
        let data = response.data(using: .utf8)!
        connection.send(content: data, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    enum CallbackError: Error {
        case noCode
    }
}
