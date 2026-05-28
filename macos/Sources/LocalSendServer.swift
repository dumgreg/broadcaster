import Foundation
import Network

class LocalSendServer {
    private let port: UInt16 = 53317
    private var listener: NWListener?
    
    var isRunning: Bool { listener != nil }

    func start() {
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
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, _, error in
            guard let _ = data, error == nil else {
                connection.cancel()
                return
            }
            // TODO: Handle HTTP request
            connection.cancel()
        }
    }
}