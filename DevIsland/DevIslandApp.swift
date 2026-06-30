import SwiftUI

@main
struct DevIslandApp: App {
    @State private var notchController = NotchController()
    @State private var l10n = LocalizationManager.shared

    var body: some Scene {
        MenuBarExtra("DevIsland", systemImage: "hammer.fill") {
            Button(action: { notchController.gitService.refreshAll() }) {
                Text("Refresh Status", bundle: l10n.bundle)
            }
            Button(action: { openSettings() }) {
                Text("Settings...", bundle: l10n.bundle)
            }
            Divider()
            Button(action: {
                notchController.stop()
                NSApplication.shared.terminate(nil)
            }) {
                Text("Quit DevIsland", bundle: l10n.bundle)
            }
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView()
        }
    }

    init() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [notchController] in
            notchController.start()
        }
    }

    private func openSettings() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
