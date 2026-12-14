import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var fanManager: FanManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        fanManager?.applyAppearance()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        fanManager?.restoreAutoOnQuitIfPossible()
    }
}

@main
struct BreezeMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var manager = FanManager()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        WindowGroup("BreezeMac", id: "main") {
            DashboardView(manager: manager)
                .preferredColorScheme(manager.settings.theme.colorScheme)
                .onAppear {
                    appDelegate.fanManager = manager
                    manager.applyAppearance()
                }
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 840, height: 650)

        Settings {
            SettingsView(manager: manager)
                .preferredColorScheme(manager.settings.theme.colorScheme)
        }

        MenuBarExtra {
            MenuBarView(manager: manager) {
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            }
            .preferredColorScheme(manager.settings.theme.colorScheme)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "fanblades.fill")
                if !manager.menuBarLabel.isEmpty {
                    Text(manager.menuBarLabel)
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
