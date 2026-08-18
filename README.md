# Open apps

A bar widget for [Omarchy](https://omarchy.org) Quattro that shows desktop icons for currently open applications.

This is a compact task list in the status bar, not a separate dock. Existing catalog docks and Alt-Tab overlays stay full-screen or pinned-app launchers; this widget only lists windows that are already open.

![Open apps in the Omarchy bar](preview.png)

## Features

- One icon per running application, resolved from Freedesktop desktop entries
- Focused app gets a small underline
- Left click focuses the app, or cycles its windows if it already has focus
- Right click opens a menu to close the window, pick a specific window, or close all windows of that app
- Middle click closes the focused window of that app
- Hover shows the app name and window titles
- Dialogs are hidden by default

## Requirements

- Omarchy Quattro (`omarchy-shell` / Quickshell)
- No extra packages, services, or helper binaries

## Install

```sh
omarchy plugin add https://github.com/Bwest8/omarchy-open-apps.git --enable
```

Place it next to the system tray:

```sh
omarchy bar move io.github.bwest8.open-apps --before omarchy.tray
```

If you cloned the built-in tray as `<username>.tray`, use that id instead of `omarchy.tray`.

## Usage

- **Left click** — focus the app, or cycle its windows
- **Right click** — open the close / window menu
- **Middle click** — close the focused window of that app
- **Hover** — app name and titles

## Configure

Optional settings on the bar layout entry in `~/.config/omarchy/shell.json`:

```json
{
  "id": "io.github.bwest8.open-apps",
  "groupByApp": true,
  "showDialogs": false,
  "hiddenAppIds": []
}
```

Or from the CLI:

```sh
omarchy bar set io.github.bwest8.open-apps groupByApp true
omarchy bar set io.github.bwest8.open-apps showDialogs false
```

- `groupByApp` — one icon per application (default `true`)
- `showDialogs` — include transient dialog windows (default `false`)
- `hiddenAppIds` — app ids to omit, such as `["org.omarchy.agent"]`

## Remove

```sh
omarchy plugin remove io.github.bwest8.open-apps
```

## License

MIT. See [LICENSE](LICENSE).
