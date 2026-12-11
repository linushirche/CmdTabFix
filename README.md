<h1 align="center">CmdTabFix</h1>

<p align="center">Cmd+Tab to an app and its minimized window actually comes back.</p>

<table>
  <tr>
    <th>Before</th>
    <th>After</th>
  </tr>
  <tr>
    <td><img src="media/before.gif" width="380"></td>
    <td><img src="media/withFix.gif" width="380"></td>
  </tr>
</table>

## The problem

On macOS, Cmd+Tab to an app whose windows are all minimized does nothing visible: the app becomes active, but its window stays in the Dock. You have to reach for the mouse or remember the hidden Option-key trick.

## What CmdTabFix does

CmdTabFix sits quietly in your menu bar and makes Cmd+Tab behave the way you'd expect:

- **Minimized windows come back:** switch to an app with Cmd+Tab and one of its minimized windows is restored.
- **Apps without windows open one:** if an app is running but has no windows at all, CmdTabFix reopens it like a Dock click would.
- **Finder shows the desktop:** Cmd+Tab to Finder without any windows hides the other apps so you see your desktop.
- **Only Cmd+Tab:** clicking the Dock, the desktop or a window works exactly as before.
- **Tiny:** one Swift file, no dependencies, near-zero CPU use.

## Installation

1. Download the latest `CmdTabFix.zip` from [Releases](../../releases) and move `CmdTabFix.app` to your Applications folder.
2. Open it. Because the app isn't notarized, macOS may block it the first time. Go to **System Settings → Privacy & Security** and click **Open Anyway**.
3. Grant Accessibility access when asked (**System Settings → Privacy & Security → Accessibility**). CmdTabFix needs this to unminimize other apps' windows.
4. Optional: add it to **System Settings → General → Login Items** so it starts automatically.

## How it works

- **Switching to another app:** CmdTabFix listens for app activations (`NSWorkspace.didActivateApplicationNotification`) and only reacts to ones caused by Cmd+Tab. It asks the Accessibility API for the app's windows and, if one is minimized, sets `kAXMinimizedAttribute` to `false` and raises it.
- **Cmd+Tab back to the app that's already in front:** macOS sends no activation event in this case, so CmdTabFix checks on Cmd release whether Tab was pressed. If the app has no visible window, it restores a minimized one the same way.
- **App running without any windows:** it reopens the app, which opens a new window, just like clicking it in the Dock.
- **Finder without windows:** instead of opening a new Finder window, it hides all other apps to reveal the desktop.

No keystrokes are simulated.

## Known limitations

- If an app has a visible window on another Space, macOS doesn't report it, so CmdTabFix may restore a minimized window even though one is open elsewhere.
- It restores one window at a time, not all of them.

## Privacy

CmdTabFix doesn't collect, store or send any data.

- **Accessibility** is used to read and change the minimized state of other apps' windows.
- To tell Cmd+Tab apart from other shortcuts, it watches modifier keys and checks whether Tab is pressed while Cmd is held. Every other key is ignored immediately; nothing is logged or saved.

## License

Code: [MIT](LICENSE). Icon © Linus Hirche, all rights reserved.
