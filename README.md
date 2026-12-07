# Tabby

Tabby is a small window switcher for macOS. It keeps only the AltTab features I use.

## What it does

- Hold Option and press Tab to show every window. Release Option to switch.
- Lists windows from all apps, Spaces, and screens, with the most recent first
- Shows minimized, hidden, and full-screen windows, and apps without windows at the end
- Shows each window as "App - Window title" with the app icon
- Opens on the screen with the mouse, with no delay
- Hides Aqua Voice and McAfee, and hides Finder when it has no windows

While the switcher is open:

| Key | Action |
| --- | --- |
| Tab, Right, Down | Next window |
| Shift+Tab, Left, Up | Previous window |
| Return or click | Switch now |
| Esc | Close the switcher |
| W | Close the window |
| M | Minimize or restore the window |
| H | Hide or show the app |
| Q | Quit the app |

## What you need

- macOS 15 or newer
- Xcode
- [Task](https://taskfile.dev)

## Run the app

Quit AltTab first, because both apps use Option+Tab.

```sh
task install
```

On first launch, allow Tabby in System Settings > Privacy & Security > Accessibility. Use the menu bar
icon to turn on Launch at Login or to quit.

## Settings

Change settings with `defaults`, then restart Tabby:

```sh
defaults write com.zergo0.tabby holdModifier control
defaults write com.zergo0.tabby hiddenApps -array com.electron.aqua-voice
defaults write com.zergo0.tabby hiddenWhenWindowless -array com.apple.finder
```

`holdModifier` is `option` (default), `control`, or `command`.

## Test

```sh
task test
task list
task smoke
```

- `task test` runs the unit tests.
- `task list` prints the windows Tabby would show, with timings.
- `task smoke` starts Tabby with Control as the hold key, switches between your real windows, and
  checks that macOS focuses the right one. It needs Accessibility access for your terminal. Do not
  use the keyboard or mouse while it runs. Add a path to save a screenshot:
  `task smoke -- /tmp/tabby.png`.
