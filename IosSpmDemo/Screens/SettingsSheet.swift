import SwiftUI

struct SettingsSheet: View {
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Catalog") {
                    Toggle("Show prices", isOn: $settings.showPrices)
                        .accessibilityIdentifier("settings.showPrices")
                    Toggle("Compact rows", isOn: $settings.compactRows)
                        .accessibilityIdentifier("settings.compactRows")
                }
                Section("General") {
                    Toggle("Notifications", isOn: $settings.notifications)
                        .accessibilityIdentifier("settings.notifications")
                    Toggle("Haptics", isOn: $settings.haptics)
                        .accessibilityIdentifier("settings.haptics")
                }
                Section {
                    Text("\(settings.enabledCount) of 4 on")
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("settings.enabledCount")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("settings.done")
                }
            }
        }
    }
}
