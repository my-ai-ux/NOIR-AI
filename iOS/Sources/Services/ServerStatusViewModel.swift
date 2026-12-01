
import Foundation
import SwiftUI

@MainActor
final class ServerStatusViewModel: ObservableObject {
    @Published private(set) var isConnected = false
    @Published private(set) var isChecking = false
    @Published private(set) var serverName = "NOIR AI"
    @Published private(set) var modelName = ""
    @Published private(set) var errorMessage = ""

    func checkConnection() async {
        guard !isChecking else { return }

        isChecking = true
        errorMessage = ""

        defer {
            isChecking = false
        }

        do {
            let health = try await APIClient.shared.checkHealth()

            isConnected = health.status.lowercased() == "online"
            serverName = health.brand
            modelName = health.model

            if !isConnected {
                errorMessage = "السيرفر غير متاح حاليًا"
            }
        } catch {
            isConnected = false
            errorMessage = error.localizedDescription
        }
    }
}
