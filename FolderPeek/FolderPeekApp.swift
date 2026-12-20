import AppKit
import SwiftUI

final class FolderPeekAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            for window in sender.windows {
                window.makeKeyAndOrderFront(nil)
            }
        }
        sender.activate(ignoringOtherApps: true)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

@main
struct FolderPeekApp: App {
    @NSApplicationDelegateAdaptor(FolderPeekAppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("FolderPeek", id: "settings") {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}
