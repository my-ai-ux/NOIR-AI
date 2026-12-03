import SwiftUI

struct AuthFlowView: View {
    @StateObject private var authState = AuthState.shared

    var body: some View {
        Group {
            if authState.isAuthenticated {
                ContentView()
            } else {
                LoginView()
            }
        }
        .preferredColorScheme(.dark)
        .environment(
            \.layoutDirection,
            .rightToLeft
        )
    }
}
