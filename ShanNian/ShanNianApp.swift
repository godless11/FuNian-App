import SwiftData
import SwiftUI

@main
struct ShanNianApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Idea.self)
    }
}
