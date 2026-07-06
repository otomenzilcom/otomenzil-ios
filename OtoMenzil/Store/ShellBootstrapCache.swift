import Foundation

enum ShellBootstrapCache {
    private static let homeKey = "otomenzil.shell.home"
    private static let carsKey = "otomenzil.shell.cars"
    private static let settingsKey = "otomenzil.shell.settings"

    @MainActor
    static func apply(to store: AppNavigationStore) -> Bool {
        let decoder = JSONDecoder()
        var restored = false

        if let data = UserDefaults.standard.data(forKey: homeKey),
           let home = try? decoder.decode(HomeResponse.self, from: data) {
            store.homeData = home
            restored = true
        }
        if let data = UserDefaults.standard.data(forKey: carsKey),
           let cars = try? decoder.decode([CarSummary].self, from: data),
           !cars.isEmpty {
            store.catalogCars = cars
            restored = true
        }
        if let data = UserDefaults.standard.data(forKey: settingsKey),
           let settings = try? decoder.decode(MobileAppSettings.self, from: data) {
            store.appSettings = settings
        }

        return restored
    }

    @MainActor
    static func save(from store: AppNavigationStore) {
        let encoder = JSONEncoder()
        if let home = store.homeData, let data = try? encoder.encode(home) {
            UserDefaults.standard.set(data, forKey: homeKey)
        }
        if !store.catalogCars.isEmpty, let data = try? encoder.encode(store.catalogCars) {
            UserDefaults.standard.set(data, forKey: carsKey)
        }
        if let settings = store.appSettings, let data = try? encoder.encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }
}
