# Revenant OS Field & Navigation Tools

`revenant-field` provides offline field navigation, GPS diagnostics, screen torch/SOS, first-aid reference, solar/battery estimation, and field power-save controls.

Heavy navigation and GPS packages (`viking`, `gpsd`, `gpsd-clients`, ~5 MB download / ~11 MB installed) live in the optional `field` pack:

```bash
sudo revenant-packs install field
```

The lightweight Python CLI `revenant-field` and `/field` agent command work in the base system for deterministic calculations, torch, first-aid reference, and power status.

## Offline Regional Maps

Regional OpenStreetMap extracts from Geofabrik are listed with their download size before you confirm:

```bash
revenant-field maps list
revenant-field maps download wales
revenant-field maps open wales
revenant-field maps remove wales
```

Every download checks its `.sha256` file and refuses any mismatch. Once downloaded under `~/.local/share/revenant/maps`, maps work completely offline in `viking`.

## Live GPS, Maidenhead Grid, and Bearing

```bash
revenant-field gps
revenant-field grid 51.5074 -0.1278
revenant-field grid IO91wm
revenant-field bearing IO91wm IO83ri
```

If `gpsd` is unavailable or has no 2D/3D fix, `revenant-field gps` reports an honest unavailable state and never displays a stale position as current.

## Screen Torch and SOS Strobe

```bash
revenant-field torch
revenant-field torch --sos --brightness 100
```

Press `Esc`, `q`, or click the **STOP TORCH** button to exit immediately and restore your previous backlight level.

## First-Aid Reference

> [!IMPORTANT]
> The offline first-aid reference does not replace certified training or professional emergency services. Do not use it to diagnose medical conditions.

```bash
revenant-field firstaid
revenant-field firstaid bleeding
revenant-field firstaid cpr
```

## Solar and Field Power Mode

```bash
revenant-field solar 60 4.5 62 20
revenant-field power status
revenant-field power save
revenant-field power restore
```
