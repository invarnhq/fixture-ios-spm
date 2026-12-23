import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var settings: SettingsStore
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.seal")
                            .imageScale(.large)
                            .foregroundStyle(.tint)
                        Text("Invarn fixture: ios-spm")
                            .font(.headline)
                        Text("If you see this, the build is wired.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                Section("Screens") {
                    NavigationLink {
                        CatalogScreen()
                    } label: {
                        Label("Catalog", systemImage: "list.bullet")
                    }
                    .accessibilityIdentifier("home.catalog")

                    NavigationLink {
                        CounterScreen()
                    } label: {
                        Label("Counter", systemImage: "plusminus")
                    }
                    .accessibilityIdentifier("home.counter")

                    NavigationLink {
                        SignUpScreen()
                    } label: {
                        Label("Sign up", systemImage: "person.badge.plus")
                    }
                    .accessibilityIdentifier("home.signup")

                    Button {
                        showingSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .accessibilityIdentifier("home.settings")
                }
                Section {
                    Text(settings.summary)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("home.settingsSummary")
                }
            }
            .navigationTitle("Demo")
            .sheet(isPresented: $showingSettings) {
                SettingsSheet()
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SettingsStore(defaults: .standard))
}

/// Trivial computation under test — exists so the unit test target has
/// something to exercise without needing access to private SwiftUI APIs.
enum Greeter {
    static func greet(_ name: String) -> String {
        "Hello, \(name)!"
    }
}
