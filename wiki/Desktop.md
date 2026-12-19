# Desktop Environments (XFCE and i3)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## What It Does

Revenant OS ships both **XFCE** (familiar full desktop) and **i3** (lightweight tiling window manager for low-RAM Toughbooks).

## Switching Sessions

Choose XFCE or i3 on the LightDM login screen, or set your default session from a terminal:

```bash
switch-to-i3
switch-to-xfce
```

## Keyboard Shortcuts

- **Both XFCE & i3**:
  - `Super+B`: Launch Bugalugs Online (`muse.ai`)
  - `Super+M`: Launch local offline voice coordinator (`revenant-voice`)
- **i3 Window Manager**:
  - `Super+Enter` / `Mod+Enter`: Open terminal
  - `Super+d` / `Mod+d`: Application launcher (`dmenu`)
  - `Super+F1`: Open `revenant-i3-help` cheat sheet
  - `Super+Shift+A` / `E` / `M` / `S`: Open `revenant-agent` (General / Electronics / Mechanic / SysAdmin)
  - `Alt+Ctrl+M`: Alternate `revenant-voice` binding

## HUD Telemetry Bar

`revenant-agent` displays a live bottom telemetry HUD showing active mode (`/local` vs `/cloud`), persona, model, and RAM/CPU state.
