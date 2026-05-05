import SwiftUI
import SwiftData

@main
struct SheetFixApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: SpreadsheetFile.self)
    }
}
