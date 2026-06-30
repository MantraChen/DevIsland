import SwiftUI

struct ContentView: View {
    @State private var l10n = LocalizationManager.shared

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "hammer.fill")
                .imageScale(.large)
                .foregroundStyle(.green)
            Text("DevIsland")
                .font(.title)
            Text("Hover over the notch area to view Git status", bundle: l10n.bundle)
                .foregroundStyle(.secondary)
        }
        .padding(40)
    }
}

#Preview {
    ContentView()
}
