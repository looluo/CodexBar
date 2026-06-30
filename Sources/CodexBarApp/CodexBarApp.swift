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
    @State private var store = UsageStore()
    private let formatter = UsageFormatter()

    var body: some Scene {
        MenuBarExtra {
            menuContent
        } label: {
            MenuBarStatusView(rows: rows)
                .task {
                    await store.refresh()
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(60))
                        if !Task.isCancelled {
                            await store.refresh()
                        }
                    }
                }
        }
        .menuBarExtraStyle(.menu)
    }

    private var rows: UsageMenuRows {
        guard let snapshot = store.state.snapshot else {
            return UsageFormatter.unavailableRows
        }
        return formatter.menuRows(for: snapshot)
    }

    @ViewBuilder
    private var menuContent: some View {
        Button("Refresh") {
            Task {
                await store.refresh()
            }
        }

        if let snapshot = store.state.snapshot {
            Text("Last updated: \(snapshot.fetchedAt.formatted(date: .omitted, time: .shortened))")
            if store.state.isStale {
                Text("Showing last successful refresh")
            }
        } else {
            Text("No usage data loaded")
        }

        if let errorMessage = store.state.errorMessage {
            Divider()
            Text(errorMessage)
        }

        Divider()

        Button("Quit") {
            NSApp.terminate(nil)
        }
    }
}
