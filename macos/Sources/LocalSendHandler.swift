import Foundation

protocol LocalSendHandlerDelegate: AnyObject {
    func didReceiveNotification(_ notification: NotificationData)
}

class LocalSendHandler {
    weak var delegate: LocalSendHandlerDelegate?

    private var sessionTokens: [String: SessionInfo] = [:]

    struct SessionInfo {
        let info: DeviceInfo
        let files: [String: String]
        let startTime: Date
    }

    struct DeviceInfo: Codable {
        let alias: String
        let version: String
        let deviceModel: String?
        let deviceType: String?
        let fingerprint: String?
        let port: Int
        let protocol_: String
        let download: Bool?
    }

    struct PrepareUploadRequest: Codable {
        let info: DeviceInfo
        let files: [String: FileInfo]
    }

    struct FileInfo: Codable {
        let id: String
        let fileName: String
        let size: Int
        let fileType: String
        let sha256: String?
        let preview: String?
    }

    struct PrepareUploadResponse: Codable {
        let sessionId: String
        let files: [String: String]
    }

    func handleRequest(
        method: String,
        path: String,
        query: [String: String],
        headers: [String: String],
        body: Data
    ) -> (statusCode: Int, headers: [String: String], body: Data?) {

        if path == "/api/localsend/v2/prepare-upload" && method == "POST" {
            return handlePrepareUpload(body: body)
        } else if path == "/api/localsend/v2/upload" && method == "POST" {
            return handleUpload(query: query, body: body)
        } else if path == "/api/localsend/v2/cancel" && method == "POST" {
            return handleCancel(query: query)
        } else if path.hasPrefix("/api/localsend/v2/register") || path.hasPrefix("/api/localsend/v1/register") {
            return handleRegister(body: body)
        } else if path.hasPrefix("/api/localsend/v2/info") || path == "/info" {
            return handleInfo()
        }

        return (statusCode: 404, headers: [:], body: nil)
    }

    private func handlePrepareUpload(body: Data) -> (statusCode: Int, headers: [String: String], body: Data?) {
        do {
            let request = try JSONDecoder().decode(PrepareUploadRequest.self, from: body)

            let sessionId = UUID().uuidString
            var files: [String: String] = [:]
            for (fileId, _) in request.files {
                files[fileId] = UUID().uuidString
            }

            let sessionInfo = SessionInfo(info: request.info, files: files, startTime: Date())
            sessionTokens[sessionId] = sessionInfo

            let response = PrepareUploadResponse(sessionId: sessionId, files: files)
            let responseData = try JSONEncoder().encode(response)

            return (statusCode: 200, headers: ["Content-Type": "application/json"], body: responseData)
        } catch {
            return (statusCode: 400, headers: [:], body: nil)
        }
    }

    private func handleUpload(query: [String: String], body: Data) -> (statusCode: Int, headers: [String: String], body: Data?) {
        guard let sessionId = query["sessionId"],
              let fileId = query["fileId"],
              let token = query["token"] else {
            return (statusCode: 400, headers: [:], body: nil)
        }

        guard let session = sessionTokens[sessionId],
              session.files[fileId] == token else {
            return (statusCode: 403, headers: [:], body: nil)
        }

        do {
            let notification = try JSONDecoder().decode(NotificationData.self, from: body)

            if notification.type == "notification" {
                DispatchQueue.main.async {
                    self.delegate?.didReceiveNotification(notification)
                }
            }

            sessionTokens.removeValue(forKey: sessionId)
            return (statusCode: 200, headers: [:], body: nil)
        } catch {
            return (statusCode: 400, headers: [:], body: nil)
        }
    }

    private func handleCancel(query: [String: String]) -> (statusCode: Int, headers: [String: String], body: Data?) {
        if let sessionId = query["sessionId"] {
            sessionTokens.removeValue(forKey: sessionId)
        }
        return (statusCode: 200, headers: [:], body: nil)
    }

    private func handleRegister(body: Data) -> (statusCode: Int, headers: [String: String], body: Data?) {
        return (statusCode: 200, headers: ["Content-Type": "application/json"], body: body)
    }

    private func handleInfo() -> (statusCode: Int, headers: [String: String], body: Data?) {
        let response: [String: Any] = [
            "alias": "Broadcastly Mac",
            "version": "2.0",
            "deviceModel": "Mac",
            "deviceType": "desktop",
            "port": 53317,
            "protocol": "https",
            "download": false
        ]

        do {
            let data = try JSONSerialization.data(withJSONObject: response)
            return (statusCode: 200, headers: ["Content-Type": "application/json"], body: data)
        } catch {
            return (statusCode: 500, headers: [:], body: nil)
        }
    }
}
