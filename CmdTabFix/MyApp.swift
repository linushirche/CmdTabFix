import SwiftUI
import ApplicationServices

@main struct MyApp: App {
    @State private var restorer = MinimizedWindowRestorer()

    var body: some Scene {
        MenuBarExtra("Unminimizer", systemImage: "macwindow") {
            Button("Quit") { NSApp.terminate(nil) }
        }
    }
}

/// Un-minimizes a window of the app you Cmd+Tab to. Needs Accessibility permission.
final class MinimizedWindowRestorer {
    private var commandWasDown = false

    init() {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)

        // Switched to another app: restore its first minimized window.
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { note in
            if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                Self.restore(app)
            }
        }

        // Cmd+Tab to the already-active app doesn't trigger an activation, so on Cmd release
        // restore the frontmost app's minimized window if it has no visible ones.
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self else { return }
            let commandDown = event.modifierFlags.contains(.command)
            defer { commandWasDown = commandDown }
            guard commandWasDown, !commandDown else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                if let app = NSWorkspace.shared.frontmostApplication {
                    Self.restore(app, onCmdRelease: true)
                }
            }
        }
    }

    nonisolated private static func restore(_ app: NSRunningApplication, onCmdRelease: Bool = false) {
        guard let windows = attribute(AXUIElementCreateApplication(app.processIdentifier), kAXWindowsAttribute) as? [AXUIElement] else { return }
        // Visible = an un-minimized regular window (skips things like Finder's desktop).
        let hasVisible = windows.contains {
            !isMinimized($0) && attribute($0, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole
        }
        if let window = windows.first(where: isMinimized) {
            if onCmdRelease && hasVisible { return }
            AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        } else if !hasVisible, !onCmdRelease, let url = app.bundleURL {
            // No windows at all: "reopen" the app, like clicking its Dock icon.
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
    }

    nonisolated private static func isMinimized(_ window: AXUIElement) -> Bool {
        attribute(window, kAXMinimizedAttribute) as? Bool == true
    }

    nonisolated private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
    }
}
