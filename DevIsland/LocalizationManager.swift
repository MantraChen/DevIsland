import Foundation
import Observation

@Observable
final class LocalizationManager {
    static let shared = LocalizationManager()

    var language: String = "en"
    private(set) var bundle: Bundle = .main

    private init() {
        let saved = UserDefaults.standard.string(forKey: "AppLanguage") ?? "en"
        applyLanguage(saved)
    }

    func setLanguage(_ lang: String) {
        applyLanguage(lang)
    }

    private func applyLanguage(_ lang: String) {
        language = lang
        UserDefaults.standard.set(lang, forKey: "AppLanguage")
        if let path = Bundle.main.path(forResource: lang, ofType: "lproj"),
           let b = Bundle(path: path) {
            bundle = b
        } else {
            bundle = .main
        }
    }

    func localized(_ key: String) -> String {
        NSLocalizedString(key, bundle: bundle, comment: "")
    }
}
