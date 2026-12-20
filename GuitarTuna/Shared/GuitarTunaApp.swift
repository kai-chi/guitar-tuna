import SwiftUI

@main
struct GuitarTunaApp: App {
    init() {
        AudioSession.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.light)
        }
    }
}
