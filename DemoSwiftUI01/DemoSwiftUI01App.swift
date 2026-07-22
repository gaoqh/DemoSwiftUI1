import SwiftUI

@main
struct DemoSwiftUI01App: App {
    @StateObject private var appViewModel = DemoAppViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appViewModel)
        }
    }
}
