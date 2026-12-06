import SwiftUI

/// Minimal host screen. iOS requires every keyboard to ship inside an app.
struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Fasterboard")
                .font(.largeTitle.bold())
            Text("Settings › General › Keyboard › Keyboards › Add New Keyboard › Fasterboard")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
    }
}
