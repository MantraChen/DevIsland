import SwiftUI

struct SettingsView: View {
    @State private var l10n = LocalizationManager.shared

    var body: some View {
        Form {
            Picker(selection: Binding(
                get: { l10n.language },
                set: { l10n.setLanguage($0) }
            )) {
                Text("English").tag("en")
                Text("中文").tag("zh-Hans")
            } label: {
                Text("Language", bundle: l10n.bundle)
            }
        }
        .formStyle(.grouped)
        .frame(width: 320, height: 120)
    }
}
