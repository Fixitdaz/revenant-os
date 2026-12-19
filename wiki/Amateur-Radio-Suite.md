# Amateur Radio Suite

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

> **Licence Reminder:** Transmit only on frequencies and modes permitted by your amateur radio licence.

## What It Does

Provides deterministic offline ham radio calculators, ADIF 3.1.4 logging, CAT/SDR sweeps, and optional online propagation/callsign lookups. Heavy SDR/digital-mode APT packages (`wsjtx`, `fldigi`, `direwolf`, `rtl-sdr`, `gqrx-sdr`, `chirp`, `gpsd`, `chrony`, `hamlib`) are gated in the optional `ham` pack (~95 MB download / ~290 MB installed).

## How to Open It

Run `ham` or `revenant-agent --mode ham` in a terminal, or type `/ham` inside `revenant-agent`.

## Commands & Worked Examples

- `/grid <lat> <lon>` or `/grid <locator>`: Convert coordinates and Maidenhead locators offline.
- `/dist <grid1> <grid2>`: Great-circle distance and beam heading offline.
- `/band <band>`: UK Ofcom / IARU Region 1 band plan plus dipole/quarter-wave cut lengths.
- `/qso <call> <band> <mode> [rst_sent] [rst_rcvd]` and `/qso list`: Log contacts to ADIF 3.1.4.
- `/rig`: Scan connected CAT serial ports, RTL-SDR USB dongles, and NTP/GPS clock sync.
- `/solar` and `/call <callsign>`: Fetch live NOAA/HamQSL propagation and `callook.info` DXCC details (requires internet).

```text
> /band 20m
> /dist IO91wm JN58td
```

## Files & Folders

- ADIF logs: `~/Ham-Logs/`
- Optional `ham` pack: `sudo revenant-packs install ham` / `sudo revenant-packs remove ham`
