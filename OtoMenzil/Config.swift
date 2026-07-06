import Foundation

enum AppConfig {
    /// Canlı site adresin — sonunda / olmasın.
    /// Localhost XAMPP testi için: "http://127.0.0.1/wordpress"
    static let siteBaseURL = "https://www.otomenzil.com"

    static var apiBaseURL: URL {
        // Sondaki / önemli — yoksa "home" yolu v1 yerine geçer ve 404 olur.
        URL(string: siteBaseURL + "/wp-json/otomenzil/v1/")!
    }
}
