import Combine
import Foundation

/// App settings, saved to UserDefaults so they survive a relaunch.
final class SettingsStore: ObservableObject {
    enum Key: String, CaseIterable {
        case showPrices = "settings.showPrices"
        case compactRows = "settings.compactRows"
        case notifications = "settings.notifications"
        case haptics = "settings.haptics"

        var defaultValue: Bool {
            switch self {
            case .showPrices, .haptics: return true
            case .compactRows, .notifications: return false
            }
        }
    }

    private let defaults: UserDefaults

    @Published var showPrices: Bool { didSet { save(showPrices, .showPrices) } }
    @Published var compactRows: Bool { didSet { save(compactRows, .compactRows) } }
    @Published var notifications: Bool { didSet { save(notifications, .notifications) } }
    @Published var haptics: Bool { didSet { save(haptics, .haptics) } }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        showPrices = Self.load(.showPrices, from: defaults)
        compactRows = Self.load(.compactRows, from: defaults)
        notifications = Self.load(.notifications, from: defaults)
        haptics = Self.load(.haptics, from: defaults)
    }

    /// Back to the defaults, and forgets anything saved.
    func reset() {
        showPrices = Key.showPrices.defaultValue
        compactRows = Key.compactRows.defaultValue
        notifications = Key.notifications.defaultValue
        haptics = Key.haptics.defaultValue
        // After the assignments above, whose didSet saves each value.
        for key in Key.allCases { defaults.removeObject(forKey: key.rawValue) }
    }

    var summary: String {
        let prices = showPrices ? "Prices shown" : "Prices hidden"
        let rows = compactRows ? "compact rows" : "regular rows"
        return "\(prices), \(rows)"
    }

    var enabledCount: Int {
        [showPrices, compactRows, notifications, haptics].filter { $0 }.count
    }

    private func save(_ value: Bool, _ key: Key) {
        defaults.set(value, forKey: key.rawValue)
    }

    private static func load(_ key: Key, from defaults: UserDefaults) -> Bool {
        defaults.object(forKey: key.rawValue) as? Bool ?? key.defaultValue
    }
}
