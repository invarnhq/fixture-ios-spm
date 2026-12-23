import SwiftUI
import UIKit

@main
struct IosSpmDemoApp: App {
    /// Launch arguments the UI tests pass in.
    enum LaunchArgument {
        /// Turns off UIKit animations so UI tests do not wait on them.
        static let uiTesting = "-ui-testing"
        /// Forgets saved settings before the first screen appears.
        static let resetSettings = "-reset-settings"
    }

    @StateObject private var settings: SettingsStore

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains(LaunchArgument.uiTesting) {
            UIView.setAnimationsEnabled(false)
        }
        let store = SettingsStore(defaults: .standard)
        if arguments.contains(LaunchArgument.resetSettings) {
            store.reset()
        }
        _settings = StateObject(wrappedValue: store)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
        }
    }
}
