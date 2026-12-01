import SwiftUI

struct AuthFlowView: View {
    var body: some View {
        LoginView()
            .preferredColorScheme(.dark)
            .environment(
                \.layoutDirection,
                .rightToLeft
            )
    }
}
