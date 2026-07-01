import AppKit

@main
struct CodexBarApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let controller = MenuBarController()
        app.delegate = controller
        app.run()
    }
}
