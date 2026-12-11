import SwiftUI
import ApplicationServices

@main struct CmdTabFix: App {
    @State private var restorer = RestoreMinimizedWindow()
    
    var body: some Scene {
        MenuBarExtra("CmdTabFix", systemImage: "macwindow") {
            Button("Quit") { NSApp.terminate(nil)}
        }
    }
}

final class RestoreMinimizedWindow {
    private var cmdWasDown = false
    
    nonisolated private static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
    }
    
    nonisolated private static func isMinimized(_ window: AXUIElement) -> Bool {
        attribute(window, kAXMinimizedAttribute) as? Bool == true
    }
    
    nonisolated private static func restore(_ app: NSRunningApplication, onCmdRelease: Bool = false) {
        guard let windows = attribute(AXUIElementCreateApplication(app.processIdentifier), kAXWindowsAttribute) as? [AXUIElement] else { return }
        let hasVisible = windows.contains {
            !isMinimized($0) && attribute($0, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole
        }
        if let window = windows.first(where: isMinimized) {
            if onCmdRelease && hasVisible { return }
            AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        } else if !hasVisible, !onCmdRelease, let url = app.bundleURL { // When the app has no open windows but still shows up as running > Acts like clicking it on the dock > opens NEW window
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
    }
    
    init() {
        print("Accessibility trusted:", AXIsProcessTrusted())
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        
        // Unminimize first minimized window
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) {
            note in if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                Self.restore(app)
            }
        }
        
        // Case: App is already in Front; windows minimized
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self else { return }
            let cmdDown = event.modifierFlags.contains(.command)
            defer { cmdWasDown = cmdDown }
            guard cmdWasDown, !cmdDown else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                if let app = NSWorkspace.shared.frontmostApplication {
                    Self.restore(app, onCmdRelease: true)
                }
            }
        }
    }
}
