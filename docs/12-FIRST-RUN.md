# Revenant OS First-Run Setup Wizard (`revenant-first-run`)

The first-run setup wizard runs automatically once when you log in to XFCE or i3 for the first time. You can skip it at any point, resume an interrupted run, or rerun it later.

---

## Launching and Rerunning

- **Automatic on first login**: Runs via `/etc/xdg/autostart/revenant-first-run.desktop` (XFCE) and `exec --no-startup-id /usr/local/bin/revenant-first-run --autostart` (i3). Once completed or skipped, it does not pop up again automatically.
- **From the desktop menu**: Open **Revenant First-Run Setup Wizard** in Settings / System.
- **From a terminal**:
  ```bash
  revenant-first-run --rerun      # Run from Step 1 in GTK3 (or terminal if no display)
  revenant-first-run --terminal   # Force keyboard-only terminal mode
  revenant-first-run --status     # Inspect saved wizard state JSON
  revenant-first-run --help       # Show CLI options
  ```
- **Inside `revenant-agent`**: Type `/wizard`.

---

## What the Wizard Configures

1. **Roles**: Select one or more roles (General, Ham Radio, Mechanic, Electronics, Sysadmin, Field, Security, Accessibility, Rescue). The wizard displays live download and disk sizes for every available optional pack.
2. **Locale and Units**: Set language, keyboard layout, metric or imperial units, and time zone (defaults to your current system timezone or `UTC`, and applies `timedatectl set-timezone <Region/City>` when finished).
3. **Offline Voice**: Enable or disable Piper neural talkback and pick from installed Piper ONNX voices in `/opt/piper/models/`.
4. **Local AI Model (RAM-Aware)**:
   - Under **6 GB RAM**: Recommends and keeps `Qwen2.5-Coder-1.5B` (~1.6 GB RAM) so your Toughbook stays responsive without heavy swapping.
   - **6 GB RAM or more**: Offers `Qwen2.5-Coder-3B` (~2.1 GB download, ~3.0 GB RAM) or `1.5B`.
   - `sudo revenant-update` respects this saved preference and never downloads the 3B model silently.
5. **Bugalugs Online (Muse)**: Explains that Bugalugs runs at `https://muse.ai` with your own Muse account (`Super+B`), while local mode remains `Revenant Local Agent (Offline)`.
6. **Optional Tailscale Bridge**: Explains that Tailscale is off by default, never auto-joins, and never enables Funnel. Defaults to Skip.
7. **Privacy**: Plain-English summary of what stays on your Toughbook versus what leaves when you use online features.
8. **Accessibility**: Immediately toggles XFCE large text (`120 DPI`), high contrast theme, and voice-first mode. Clearly notes that **Orca screen reader** and **dyslexia-friendly fonts** are not in the base ISO and are available through the optional Accessibility pack (`sudo revenant-packs install accessibility`, ~12 MB DL / ~58 MB disk).
9. **Summary**: Shows your selected roles, pack install commands, and skipped items.

---

## Keyboard-Only Navigation & Offline Use

- The wizard requires **zero internet access** to complete.
- In GTK3 mode, use `Tab` / `Shift+Tab`, `Space` to toggle checkboxes, `Alt+N` (Next), `Alt+B` (Back), and `Esc` (Skip).
- In terminal mode (`--terminal` or headless), type `skip` at any prompt to exit cleanly.
- Progress (`last_step`) is saved to `~/.config/revenant/first-run.json` after every step so an interrupted setup resumes where you left off.
