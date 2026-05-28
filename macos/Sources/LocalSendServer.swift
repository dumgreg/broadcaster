import Foundation
import Network

protocol LocalSendServerDelegate: AnyObject {
    func localSendServer(_ server: LocalSendServer, didReceiveNotification notification: NotificationData)
}

class LocalSendServer: NSObject {
    weak var delegate: LocalSendServerDelegate?

    private let port: UInt16 = 53317
    private var listener: NWListener?
    private let handler = LocalSendHandler()

    var isRunning: Bool { listener != nil }

    func start() {
        handler.delegate = self

        do {
            let parameters = NWParameters.tcp
            parameters.allowLocalEndpointReuse = true

            listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: port)!)
            listener?.stateUpdateHandler = { [weak self] state in
                switch state {
                case .ready:
                    print("LocalSend server listening on port \(self?.port ?? 0)")
                case .failed(let error):
                    print("LocalSend server failed: \(error)")
                    self?.listener = nil
                default:
                    break
                }
            }

            listener?.newConnectionHandler = { [weak self] connection in
                self?.handleConnection(connection)
            }

            listener?.start(queue: .main)
        } catch {
            print("Failed to start LocalSend server: \(error)")
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handleConnection(_ connection: NWConnection) {
        connection.start(queue: .global())

        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, error in
            guard let self = self, let data = data, error == nil else {
                connection.cancel()
                return
            }

            self.processHTTPRequest(data: data, connection: connection)
        }
    }

    private func processHTTPRequest(data: Data, connection: NWConnection) {
        guard let requestString = String(data: data, encoding: .utf8) else {
            connection.cancel()
            return
        }

        let lines = requestString.components(separatedBy: "\r\n")
        guard let firstLine = lines.first else {
            connection.cancel()
            return
        }

        let parts = firstLine.components(separatedBy: " ")
        guard parts.count >= 3 else {
            connection.cancel()
            return
        }

        let method = parts[0]
        let path = parts[1]

        var headers: [String: String] = [:]
        var bodyStartIndex = 0
        for (index, line) in lines.enumerated() {
            if line.isEmpty {
                bodyStartIndex = index + 1
                break
            }
            if index > 0 {
                let headerParts = line.components(separatedBy: ": ")
                if headerParts.count >= 2 {
                    let key = headerParts[0].lowercased()
                    let value = headerParts.dropFirst().joined(separator: ": ")
                    headers[key] = value
                }
            }
        }

        var query: [String: String] = [:]
        if let queryStart = path.firstIndex(of: "?"),
           let pathEnd = path.firstIndex(of: "?") {
            let queryString = String(path[queryStart...]).dropFirst()
            for param in queryString.components(separatedBy: "&") {
                let keyValue = param.components(separatedBy: "=")
                if keyValue.count == 2 {
                    query[keyValue[0]] = keyValue[1].removingPercentEncoding ?? keyValue[1]
                }
            }
        }

        let cleanPath = path.components(separatedBy: "?").first ?? path

        let bodyLength = Int(headers["content-length"] ?? "0") ?? 0
        var body = Data()
        if bodyLength > 0 && bodyStartIndex < lines.count {
            let bodyLines = lines[bodyStartIndex...].joined(separator: "\r\n")
            body = bodyLines.data(using: .utf8) ?? Data()
        }

        let response = handler.handleRequest(
            method: method,
            path: cleanPath,
            query: query,
            headers: headers,
            body: body
        )

        let responseBody = response.body ?? Data()
        let statusText: String
        switch response.statusCode {
        case 200: statusText = "OK"
        case 400: statusText = "Bad Request"
        case 403: statusText = "Forbidden"
        case 404: statusText = "Not Found"
        default: statusText = "Unknown"
        }

        var responseHeader = "HTTP/1.1 \(response.statusCode) \(statusText)\r\n"
        for (key, value) in response.headers {
            responseHeader += "\(key): \(value)\r\n"
        }
        if !responseBody.isEmpty {
            responseHeader += "Content-Length: \(responseBody.count)\r\n"
        }
        responseHeader += "\r\n"

        var responseData = responseHeader.data(using: .utf8) ?? Data()
        responseData.append(responseBody)

        connection.send(content: responseData, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}

extension LocalSendServer: LocalSendHandlerDelegate {
    func didReceiveNotification(_ notification: NotificationData) {
        delegate?.localSendServer(self, didReceiveNotification: notification)
    }
}
