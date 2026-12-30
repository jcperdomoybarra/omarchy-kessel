# Omarchy Kessel

Bar widget (`K` toggle) and passive Wayland `layer-shell` click overlay for [Kessel](https://github.com/jcperdomoybarra/kessel) — desktop and browser automation for LLM agents on Linux.

![Kessel Omarchy bar widget and Wayland overlay](preview.gif)

## Install

### Step 1 — Install Kessel (required)

This plugin is the Omarchy bar widget and visual overlay for Kessel. Install Kessel first (always pulls the latest version):

```bash
git clone --depth 1 https://github.com/jcperdomoybarra/kessel.git ~/.local/share/kessel/src && python3 ~/.local/share/kessel/src/install.py
```

### Step 2 — Add the Omarchy bar plugin

```bash
omarchy plugin add https://github.com/jcperdomoybarra/omarchy-kessel.git --enable
```

## Uninstall

Remove the bar plugin:

```bash
omarchy plugin remove jcperdomoybarra.kessel-cdp
```

To also remove Kessel itself, run `kessel uninstall` (or `kessel uninstall --purge`).

## What it does

- Left-click the `K` bar button to toggle Kessel's isolated-profile Chromium/Brave CDP bridge (`kessel cdp toggle --launch --json`). Right-click to launch the isolated browser window.
- Shows the live tab count when active. State updates instantly via `FileView` on `~/.config/kessel/cdp.json`.
- Hosts the passive, click-through Wayland `layer-shell` overlay via `$XDG_RUNTIME_DIR/kessel-overlay.sock` (~0.06 ms per event, no focus or pointer steal).

## Security

- No `sudo`, `pkexec`, or install shell scripts are required.
- Pure QML plugin (`manifest.json`, `BarWidget.qml`, `i18n/`).
- The runtime socket lives strictly under `$XDG_RUNTIME_DIR/kessel-overlay.sock` (never `/tmp` when `XDG_RUNTIME_DIR` is set). CDP is loopback-only (`127.0.0.1`) and uses an isolated browser profile.
- Upstream project: [jcperdomoybarra/kessel](https://github.com/jcperdomoybarra/kessel).

## License

[MIT](LICENSE)
