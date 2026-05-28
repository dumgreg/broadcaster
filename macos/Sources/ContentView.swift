import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 20) {
            Text("Broadcastly")
                .font(.title)
            Text("Waiting for notifications...")
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(width: 300, height: 400)
    }
}