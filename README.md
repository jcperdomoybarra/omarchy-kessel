# Omarchy Kessel

**Give your coding agent real hands on Omarchy.** Official Omarchy bar widget (`K` toggle) and live Wayland click overlay for [Kessel](https://github.com/jcperdomoybarra/kessel).

![License: MIT](https://img.shields.io/badge/license-MIT-green)
![Omarchy Bar Widget](https://img.shields.io/badge/Omarchy-Bar%20Widget-orange)
[![GitHub Sponsors](https://img.shields.io/badge/Sponsor-GitHub-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/jcperdomoybarra)
[![Ko-fi](https://img.shields.io/badge/Support-Ko--fi-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/jcperdomoybarra)

![Kessel Omarchy bar widget and Wayland overlay](preview.gif)

## What is Kessel?

[Kessel](https://github.com/jcperdomoybarra/kessel) is a standalone **computer-use MCP server** (desktop and browser automation) for **Claude Code, OpenCode, Codex, Antigravity, and Hermes** on Omarchy. Instead of burning turns in a slow screenshot loop, it drives your apps via AT-SPI2, isolated-profile browser CDP, and local OCR, running whole multi-step batches locally with **`0 MB` idle RAM** (no daemon).

Pair it with **Superwhisper** on Omarchy for real voice-to-desktop control: speak the task, your agent plans it, Kessel clicks and types it.

## What this plugin adds to Omarchy

- **One-click `K` toggle in your bar:** left-click to start or stop Kessel's isolated Chromium/Brave CDP bridge (`kessel cdp toggle --launch --json`), keeping your personal browser profile untouched. Right-click to open the isolated browser window.
- **Live tab counter:** shows active tab count when CDP is running, updated instantly via `FileView` on `~/.config/kessel/cdp.json`.
- **Real-time click overlay:** hosts a passive, click-through Wayland `layer-shell` overlay over `$XDG_RUNTIME_DIR/kessel-overlay.sock` (~0.06 ms per event, zero focus or pointer steal) so you see exactly where your agent clicks and types.

## Install

### Step 1: Install Kessel (required)

This plugin is the Omarchy bar widget and visual overlay for Kessel. Install the latest version of Kessel first by following the [Kessel Quick Start guide](https://github.com/jcperdomoybarra/kessel#quick-start).

### Step 2: Add the Omarchy bar plugin

```bash
omarchy plugin add https://github.com/jcperdomoybarra/omarchy-kessel.git --enable
```

## Uninstall

Remove the bar plugin:

```bash
omarchy plugin remove jcperdomoybarra.kessel-cdp
```

To also remove Kessel itself, run `kessel uninstall` (or `kessel uninstall --purge`).

## Security

- No `sudo`, `pkexec`, or install shell scripts are required.
- Pure QML plugin (`manifest.json`, `BarWidget.qml`, `i18n/`).
- The overlay socket lives strictly under `$XDG_RUNTIME_DIR/kessel-overlay.sock` (the listener is disabled when `XDG_RUNTIME_DIR` is unset, never falling back to `/tmp`) with a per-connection byte cap enforced as chunks arrive. CDP is loopback-only (`127.0.0.1`) and uses an isolated browser profile.
- Upstream project: [jcperdomoybarra/kessel](https://github.com/jcperdomoybarra/kessel).

## Support

If Kessel saves you time:

[![GitHub Sponsors](https://img.shields.io/badge/Sponsor-GitHub-ea4aaa?style=for-the-badge&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/jcperdomoybarra)
[![Ko-fi](https://img.shields.io/badge/Support-Ko--fi-FF5E5B?style=for-the-badge&logo=ko-fi&logoColor=white)](https://ko-fi.com/jcperdomoybarra)

## License

[MIT](LICENSE)
