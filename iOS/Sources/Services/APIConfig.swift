
import Foundation

enum APIConfig {
    static let baseURL = URL(
        string: "https://noir-agent.duckdns.org"
    )!

    static let requestTimeout: TimeInterval = 60
}
