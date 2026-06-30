import AppKit
import CodexBarCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}

@main
struct CodexBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra(CodexBarCore.name, systemImage: "circle") {
            Text(CodexBarCore.name)

            Button("Quit") {
                NSApp.terminate(nil)
            }
        }
    }
}
