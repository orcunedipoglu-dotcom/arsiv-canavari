import SwiftUI

@main
struct ArsivCanavariApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 1040, minHeight: 680)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1180, height: 780)
        .commands { AppHelpCommands() }

        Window("Yardım", id: "help") {
            HelpAboutView()
                .frame(width: 460, height: 340)
        }
        .windowResizability(.contentSize)
    }
}

private struct AppHelpCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    @AppStorage("interfaceLanguage") private var interfaceLanguage = "system"

    private var localeIdentifier: String {
        interfaceLanguage == "system" ? (Locale.preferredLanguages.first ?? "tr") : interfaceLanguage
    }

    var body: some Commands {
        CommandGroup(after: .help) {
            Button(AppLocalization.string("Arşiv Canavarı Hakkında", localeIdentifier: localeIdentifier)) {
                openWindow(id: "help")
            }
        }
    }
}
