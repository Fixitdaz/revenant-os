# Amateur Radio / Ham Field Operator Suite (Build 21.2)

Revenant OS transforms a rugged Panasonic Toughbook into a complete portable **Amateur Radio (Ham) Field Station** for POTA, SOTA, Field Day, RAYNET, and off-grid digital modes—defaulting to **UK Ofcom / ITU Region 1** band plans while supporting global operations.

Launch directly into the Ham persona from any terminal with:
```bash
ham
```
Or inside `revenant-agent`:
```text
/ham
```

---

## 1. Built-In Ham Operator Commands (`revenant-agent`)

| Command | Mode | What It Does |
| :--- | :--- | :--- |
| `/ham` (or `/radio`) | Offline | Switch to the **Amateur Radio Field Operator** persona (UK Ofcom / Region 1 default). |
| `/solar` | Online | Fetches live **HF Propagation & Space Weather** (`SFI`, `A-Index`, `K-Index`, Sunspots, and 80m–10m Day/Night band conditions) from HamQSL/NOAA. |
| `/grid <locator>` | Offline | Converts 4/6/8-character Maidenhead grid locators (e.g. `IO91`, `IO91wm`) to Latitude/Longitude. |
| `/dist <grid1> <grid2>` | Offline | Computes **great-circle distance** (`km` & `miles`) plus **short-path & long-path beam azimuths** (`0–360°`). |
| `/band <band \| MHz>` | Offline | Shows UK Region 1 band limits, calling frequencies (FT8/FT4/JS8/CW/SSB/APRS), and exact **1/2-wave dipole** & **1/4-wave vertical** cut lengths. |
| `/call <CALLSIGN>` | Offline + Online | Resolves DXCC country/region offline from callsign prefix (UK `G`/`M`/`2E`/`GM`/`GW`/`GI`, etc.) and enriches via `callook.info` when online. |
| `/qso <CALL> <FREQ> <MODE> [RST] [NOTES]` | Offline | Appends a standard **ADIF 3.1.4** QSO record to `~/Ham-Logs/revenant_field_log.adi` (ready for QRZ, LoTW, POTA, or SOTA). |
| `/qso list` | Offline | Displays your last 10 logged QSOs. |
| `/rig` | Offline | Sweeps `/dev/ttyUSB*`, `/dev/ttyACM*`, USB CAT/SDR dongles (`lsusb`), `rigctl` (`hamlib`), and `chrony`/`gpsd` FT8 clock sync. |

### Autonomous Agent Tools
The `/ham` persona can also invoke `[SOLAR: now]`, `[GRID: IO91 FN31]`, `[BAND: 20m]`, and `[CALL: G0XYZ]` directly during conversations.

---

## 2. Installed Linux Ham Radio Software Stack

During `sudo revenant-update` (Tier 2.95), Revenant OS installs the native Debian Bookworm amateur radio stack and adds your user to `dialout` and `plugdev` for plug-and-play USB CAT & SDR access:

* **Digital Modes**: `wsjtx` (FT8 / FT4 / WSPR), `fldigi` (CW / PSK31 / RTTY / Olivia)
* **SDR & RF Analysis**: `rtl-sdr` (`rtl_test`, `rtl_fm`), `gqrx-sdr`
* **APRS / Packet TNC**: `direwolf` (144.800 MHz UK/EU APRS soundcard modem)
* **Rig Control & HT Programming**: `libhamlib-utils` (`rigctl` / `rigctld`), `chirp`
* **Offline FT8 Clock Sync**: `chrony` + `gpsd` / `gpsd-clients` (`gpspipe`, `cgps`)

---

## 3. Offline Field Skill Pack
Load the built-in Amateur Radio cheat sheet anytime inside `revenant-agent`:
```text
/skill amateur-radio-ham
```
Includes UK Ofcom / ITU Region 1 calling frequencies, antenna cut & balun guidelines, SWR troubleshooting, Q-codes, NATO phonetics, and `rigctl`/`direwolf`/`rtl_433` CLI examples.
