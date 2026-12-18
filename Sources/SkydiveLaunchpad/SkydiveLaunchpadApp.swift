import SwiftUI

@main
struct SkydiveLaunchpadApp: App {
    var body: some Scene {
        WindowGroup("Skydive Launchpad") {
            ContentView()
        }
        .defaultSize(width: 1120, height: 740)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
