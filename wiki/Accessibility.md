# Accessibility & Assistive Suite (`revenant-a11y` / `/a11y`) **[Beta Channel]**

> **Channel Notice:** `revenant-a11y` and the `accessibility` pack are currently in the **Beta Channel** (`sudo revenant-update --beta`).

## Built-In vs. Optional Accessibility Pack

- **Built into the base ISO**: XFCE large text (`120 DPI`), `HighContrast` theme, and `voice-first` mode (`~/.config/revenant/first-run.json`).
- **Optional `accessibility` pack (`~12 MB` download / `~58 MB` installed)**: Adds `orca` screen reader, `fonts-opendyslexic`, `speech-dispatcher`, `espeak-ng`, and `xkbset` (`sticky-keys`, `slow-keys`).

```bash
sudo revenant-packs install accessibility
```

## Toggles & Turning Features Off

```bash
revenant-a11y status
revenant-a11y on large-text
revenant-a11y on high-contrast
revenant-a11y on dyslexia-font
revenant-a11y on orca
revenant-a11y on sticky-keys
revenant-a11y on slow-keys
revenant-a11y on one-handed
revenant-a11y on voice-first
```

Turn off any single feature (`revenant-a11y off orca`) or reset all accessibility overrides at once:

```bash
revenant-a11y off all
```

All `revenant-first-run` wizard controls operate with keyboard only (`Tab`, `Space`, `Enter`, and terminal `revenant-first-run --terminal`).
