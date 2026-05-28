import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var dismissSyncEnabled = true

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Settings")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    dismiss()
                }
            }
            .padding()

            Divider()

            List {
                Section("Sync Options") {
                    Toggle("Send dismissal back to Android", isOn: $dismissSyncEnabled)

                    Text("When you dismiss a notification on Mac, it will also be dismissed on Android.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Protocol")
                        Spacer()
                        Text("LocalSend v2")
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .frame(width: 400, height: 350)
    }
}
