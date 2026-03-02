import SwiftUI

@main
struct KeyboardWipeLockApp: App {
    @StateObject private var store = LockStateStore()

    var body: some Scene {
        WindowGroup {
            MainView(store: store)
        }
    }
}
