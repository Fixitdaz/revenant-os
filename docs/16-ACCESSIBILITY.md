# Revenant OS Accessibility & Assistive Suite

You can control built-in display and voice accessibility features from `revenant-a11y` or `/a11y` inside `revenant-agent`.

To add the Orca screen reader, OpenDyslexic font, `speech-dispatcher`, `espeak-ng`, and `xkbset` (~12 MB download / ~58 MB installed):

```bash
sudo revenant-packs install accessibility
```

## Available Features

| Feature | Command to Enable | Command to Turn Off | Notes |
| :--- | :--- | :--- | :--- |
| Large text (DPI 120) | `revenant-a11y on large-text` | `revenant-a11y off large-text` | Built into base XFCE |
| High contrast theme | `revenant-a11y on high-contrast` | `revenant-a11y off high-contrast` | Built into base XFCE |
| Voice-first mode | `revenant-a11y on voice-first` | `revenant-a11y off voice-first` | Saved in `~/.config/revenant/first-run.json` |
| Orca screen reader | `revenant-a11y on orca` | `revenant-a11y off orca` | Requires `accessibility` pack |
| OpenDyslexic font | `revenant-a11y on dyslexia-font` | `revenant-a11y off dyslexia-font` | Requires `accessibility` pack |
| Sticky keys | `revenant-a11y on sticky-keys` | `revenant-a11y off sticky-keys` | Requires `accessibility` pack (`xkbset`) |
| Slow keys (200 ms) | `revenant-a11y on slow-keys` | `revenant-a11y off slow-keys` | Requires `accessibility` pack (`xkbset`) |
| One-handed layout | `revenant-a11y on one-handed` | `revenant-a11y off one-handed` | Sticky keys + optional pointer swap |

## Turning Everything Off

You can inspect your current state or reset every accessibility override in one command:

```bash
revenant-a11y status
revenant-a11y off all
```

All first-run wizard controls also work with keyboard only (`Tab`, `Space`, `Enter`, and terminal `revenant-first-run --terminal`).
