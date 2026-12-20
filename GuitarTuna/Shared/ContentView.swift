import SwiftUI

enum AppTab: String {
    case tuner, metronome
}

struct ContentView: View {
    @State private var tuner = TunerModel()
    @State private var metronome = MetronomeModel()
    /// The app reopens on the tab you used last.
    @AppStorage("selectedTab") private var selectedTab: AppTab = .tuner

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Tuner", systemImage: "tuningfork", value: .tuner) {
                TunerView(model: tuner)
            }
            Tab("Metronome", systemImage: "metronome", value: .metronome) {
                MetronomeView(model: metronome)
            }
        }
        .tint(Theme.accent)
    }
}
