import Foundation

enum APIConfig {
    private static let baseURLStorageKey = "tradebook_api_base_url"

    /// Live TradeBook FastAPI backend URL (`http://63.177.70.251/docs`).
    static let defaultBaseURL = URL(string: "http://63.177.70.251/api/v1")!

    static var baseURL: URL {
        get {
            if let saved = UserDefaults.standard.string(forKey: baseURLStorageKey),
               let url = URL(string: saved) {
                return url
            }
            return defaultBaseURL
        }
        set {
            UserDefaults.standard.set(newValue.absoluteString, forKey: baseURLStorageKey)
        }
    }
}
