# Field and Navigation Tools (`revenant-field` / `/field`)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

Install the optional `field` pack (`~5 MB` download / `~11 MB` installed) for `viking`, `gpsd`, and `gpsd-clients`:

```bash
sudo revenant-packs install field
```

## Offline Maps & GPS

- `revenant-field maps list` shows regional Geofabrik `.osm.pbf` extracts with download sizes.
- `revenant-field maps download <region>` checks SHA-256 before saving under `~/.local/share/revenant/maps` and `maps open <region>` launches `viking` completely offline.
- `revenant-field gps` queries `gpsd` for a live 2D/3D fix and reports an honest unavailable state when no fix or receiver exists (never shows a stale position as current).
- `revenant-field grid` and `revenant-field bearing` convert Maidenhead locators and compute distance and bearing offline.

## Torch, SOS, First-Aid & Power Mode

- **Torch & SOS**: `revenant-field torch` and `revenant-field torch --sos --brightness 100` open a full-screen white/SOS strobe window. Press `Esc`, `q`, or click **STOP TORCH** to exit immediately and restore brightness.
- **First-Aid Reference**: `revenant-field firstaid [topic]` shows emergency numbers by country and standard offline first-aid steps. **Disclaimer:** This reference does not replace certified training or emergency services and does not diagnose conditions.
- **Solar & Power Mode**: `revenant-field solar <panel_w> <sun_h> <batt_wh> [load_w]` estimates runtime deterministically; `revenant-field power save` / `power restore` dims backlight and adjusts CPU governor.
