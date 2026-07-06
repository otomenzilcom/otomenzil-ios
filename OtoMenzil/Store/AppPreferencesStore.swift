import Foundation
import Observation

@Observable
final class AppPreferencesStore {
    var pushNotificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(pushNotificationsEnabled, forKey: Keys.pushNotifications) }
    }

    var showVerifiedDataOnly: Bool {
        didSet { UserDefaults.standard.set(showVerifiedDataOnly, forKey: Keys.verifiedDataOnly) }
    }

    var analyticsEnabled: Bool {
        didSet { UserDefaults.standard.set(analyticsEnabled, forKey: Keys.analytics) }
    }

    var compactCatalogCards: Bool {
        didSet { UserDefaults.standard.set(compactCatalogCards, forKey: Keys.compactCards) }
    }

    var useDarkMode: Bool {
        didSet {
            UserDefaults.standard.set(useDarkMode, forKey: Keys.darkMode)
            AppTheme.syncDarkMode(useDarkMode)
        }
    }

    init() {
        let defaults = UserDefaults.standard
        pushNotificationsEnabled = defaults.object(forKey: Keys.pushNotifications) as? Bool ?? true
        showVerifiedDataOnly = defaults.object(forKey: Keys.verifiedDataOnly) as? Bool ?? false
        analyticsEnabled = defaults.object(forKey: Keys.analytics) as? Bool ?? true
        compactCatalogCards = defaults.object(forKey: Keys.compactCards) as? Bool ?? false
        useDarkMode = defaults.object(forKey: Keys.darkMode) as? Bool ?? false
        AppTheme.syncDarkMode(useDarkMode)
    }

    private enum Keys {
        static let pushNotifications = "otomenzil.pref.pushNotifications"
        static let verifiedDataOnly = "otomenzil.pref.verifiedDataOnly"
        static let analytics = "otomenzil.pref.analytics"
        static let compactCards = "otomenzil.pref.compactCards"
        static let darkMode = "otomenzil.pref.darkMode"
    }
}
