import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ContentViewModel()
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Broadcastly")
                    .font(.headline)
                Spacer()
                Button(action: { showSettings = true }) {
                    Image(systemName: "gear")
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    StatusSection(viewModel: viewModel)
                    DevicesSection(viewModel: viewModel)
                    RecentNotificationsSection(viewModel: viewModel)
                }
                .padding()
            }

            Divider()

            HStack {
                Text("v1.0.0")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .foregroundColor(.red)
            }
            .padding()
        }
        .frame(width: 350, height: 500)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}

struct StatusSection: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Status")
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack {
                Circle()
                    .fill(viewModel.isServerRunning ? Color.green : Color.red)
                    .frame(width: 10, height: 10)
                Text(viewModel.isServerRunning ? "Server Running" : "Server Stopped")
                    .font(.body)
                Spacer()
                Toggle("", isOn: $viewModel.isServerRunning)
                    .labelsHidden()
                    .onChange(of: viewModel.isServerRunning) { _, newValue in
                        viewModel.toggleServer()
                    }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct DevicesSection: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Connected Devices")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if viewModel.connectedDevices.isEmpty {
                Text("No devices connected")
                    .foregroundColor(.secondary)
            } else {
                ForEach(viewModel.connectedDevices, id: \.alias) { device in
                    HStack {
                        Image(systemName: "iphone")
                            .foregroundColor(.blue)
                        Text(device.alias)
                        Spacer()
                        Text("\(device.pendingCount)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 8)
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(10)
                    }
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct RecentNotificationsSection: View {
    @ObservedObject var viewModel: ContentViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Recent Notifications")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Button(action: { viewModel.clearNotifications() }) {
                    Text("Clear")
                        .font(.caption)
                }
                .buttonStyle(.plain)
            }

            if viewModel.recentNotifications.isEmpty {
                Text("No recent notifications")
                    .foregroundColor(.secondary)
            } else {
                ForEach(viewModel.recentNotifications.prefix(10), id: \.id) { notification in
                    NotificationRow(notification: notification)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct NotificationRow: View {
    let notification: NotificationData

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(notification.source.appName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Text(formatTime(notification.timestamp))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Text(notification.content.body)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(8)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(4)
    }

    func formatTime(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

@MainActor
class ContentViewModel: ObservableObject {
    @Published var isServerRunning = false
    @Published var connectedDevices: [DeviceRow] = []
    @Published var recentNotifications: [NotificationData] = []

    struct DeviceRow: Identifiable {
        let id = UUID()
        let alias: String
        var pendingCount: Int
    }

    func toggleServer() {
        // Server toggle handled by AppDelegate
    }

    func clearNotifications() {
        recentNotifications.removeAll()
    }

    func addNotification(_ notification: NotificationData) {
        recentNotifications.insert(notification, at: 0)
        if recentNotifications.count > 50 {
            recentNotifications = Array(recentNotifications.prefix(50))
        }
    }
}
