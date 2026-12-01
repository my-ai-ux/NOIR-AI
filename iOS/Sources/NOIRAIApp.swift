import SwiftUI

@main
struct NOIRAIApp: App {
    var body: some Scene {
        WindowGroup {
            AuthFlowView()
                .preferredColorScheme(.dark)
                .environment(
                    \.layoutDirection,
                    .rightToLeft
                )
        }
    }
}
