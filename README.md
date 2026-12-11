<h1 align="center">CmdTabFix</h1>

<p align="center">Cmd+Tab to an app and its minimized window actually comes back.</p>

---

## The problem

On macOS, Cmd+Tab to an app whose windows are all minimized does nothing visible: the app is active, but the window stays in the Dock. You have to reach for the mouse or remember the hidden Option-key trick
which is an annoying inconvenience.

## What CmdTabFix does

CmdTabFix sits quietly in your menu bar. When you switch to an app and **all** of its windows are minimized, it restores the most recent one, so Cmd+Tab works the way you'd expect.

- No custom switcher, no new shortcut: the normal Cmd+Tab keeps working as usual
- Leaves apps alone if they already have a visible window
- Tiny: one Swift file, no dependencies, near-zero CPU use

## Installation

1. Download the latest `CmdTabFix.zip` from [Releases](../../releases) and move `CmdTabFix.app` to your Applications folder.
2. Open it. Because the app isn't notarized, macOS may block it the first time. Go to **System Settings → Privacy & Security** and click **Open Anyway**.
3. Grant Accessibility access when asked (**System Settings → Privacy & Security → Accessibility**). CmdTabFix needs this to unminimize other apps' windows.
4. Optional: add it to **System Settings → General → Login Items** so it starts automatically.

## How it works

CmdTabFix listens for app activations (`NSWorkspace.didActivateApplicationNotification`). When one happens, it asks the Accessibility API for that app's standard windows. If every one of them is minimized, it sets `kAXMinimizedAttribute` to `false` on the frontmost one and raises it. No keystrokes are simulated and nothing is recorded.

## Known limitations

- If an app has a visible window on another Space, macOS doesn't report it, so CmdTabFix may restore a minimized window even though one is open elsewhere.
- It restores one window, not all of them.

## Privacy

CmdTabFix doesn't collect, store or send any data. The Accessibility permission is only used to read and change the minimized state of windows.

## License

Code: [MIT](LICENSE). Icon © Linus Hirche, all rights reserved.
