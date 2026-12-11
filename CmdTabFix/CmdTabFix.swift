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
    private var lastCmdRelease = Date.distantPast
    private var tabPressed = false
    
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
        } else if !hasVisible {
            if app.bundleIdentifier == "com.apple.finder" {
                // Finder with no windows, reveal the desktop by hiding all other apps
                for other in NSWorkspace.shared.runningApplications
                where other.activationPolicy == .regular && other != app {
                    other.hide()
                }
            } else if !onCmdRelease, let url = app.bundleURL {
                // App running without windows, act like a Dock click (opens a new window)
                NSWorkspace.shared.openApplication(at: url, configuration: .init())
            }
        }
    }
    
    init() {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
        
        // Unminimize first minimized window
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            guard let self,
                  self.cmdWasDown || Date().timeIntervalSince(self.lastCmdRelease) < 0.5,   // ignore activations not from Cmd+Tab (e.g. clicking the desktop)
                  let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            else { return }
            Self.restore(app)
        }
        
        // Remember whether Tab was pressed while Cmd was held
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 48, event.modifierFlags.contains(.command) {   // 48 = Tab
                self?.tabPressed = true
            }
        }
        
        // Case: App is already in Front; windows minimized
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self else { return }
            let cmdDown = event.modifierFlags.contains(.command)
            defer { cmdWasDown = cmdDown }
            if cmdDown, !cmdWasDown {
                tabPressed = false
                return
            }
            guard cmdWasDown, !cmdDown else { return }   // only continue on Cmd release
            lastCmdRelease = Date()
            guard tabPressed else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                if let app = NSWorkspace.shared.frontmostApplication {
                    Self.restore(app, onCmdRelease: true)
                }
            }
        }
    }
}
