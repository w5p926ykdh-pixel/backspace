import SwiftUI

@main
struct BackspaceApp: App {
    var body: some Scene {
        WindowGroup {
            ClientRootView()
                .preferredColorScheme(.dark)
                .statusBarHidden()
        }
    }
}
