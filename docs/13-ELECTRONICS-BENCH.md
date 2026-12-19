# Electronics Bench Suite (`revenant-bench`)

The Electronics Bench Suite gives you instant, offline, deterministic calculators, serial and USB inspection, a curated component and SMD marking database, a searchable formulas reference, a local PDF datasheet indexer, and Markdown bench notes.

The language model never does arithmetic that a calculator can compute exactly. The calculator calculates, and the agent explains.

---

## Base Image vs. Electronics Pack (Size Split)

- **Included in the lean base system**:
  - `/usr/local/bin/revenant-bench` (~45 KB Python CLI)
  - `/usr/share/revenant/electronics/parts_db.json` (~22 KB curated component and SMD DB)
  - `poppler-utils` (`pdftotext`, ~0.7 MB, shared with the mechanic manual indexer)
- **Installed via the optional `electronics` pack** (`~22 MB` download / `~65 MB` disk):
  - `avrdude` (~0.37 MB DL / ~1.52 MB disk)
  - `esptool` (~0.14 MB DL / ~1.27 MB disk)
  - `picocom` (~0.04 MB DL / ~0.11 MB disk) and `minicom` (~0.25 MB DL / ~1.10 MB disk)
  - `sigrok-cli` (~0.08 MB DL / ~0.19 MB disk) and `pulseview` (~0.68 MB DL + Qt5/libsigrok dependencies)
  - `usbutils` (~0.08 MB DL / ~0.31 MB disk)
- **Not included by default**: `kicad` (~50.1 MB DL / ~207.3 MB unpacked) and `arduino` (~5.85 MB DL / ~8.72 MB unpacked) are kept out of the electronics pack to protect Toughbook disk space.

---

## Deterministic Calculators

Every calculator accepts SI prefixes (`p`, `n`, `u`, `m`, `k`, `M`, `G`) and RKM notation (`4k7`, `0R47`, `10uF`), shows its working and units, and handles invalid input cleanly without tracebacks.

```bash
revenant-bench resistor red violet orange gold
revenant-bench resistor 4k7 --bands 5
revenant-bench smd 01C
revenant-bench cap 104K
revenant-bench cap --reverse 100nF
revenant-bench ohms --v 12 --r 470
revenant-bench divider --vin 12 --vout 3.3
revenant-bench led --vs 12 --vf 2.0 --if 15m
revenant-bench series-parallel parallel r 10k 10k
revenant-bench trace 2A --temp-rise 10 --oz 1
revenant-bench db power 1 100
revenant-bench freq 145M
revenant-bench reactance --l 10u --c 100p
revenant-bench battery 10Ah 1A
```

---

## Serial & USB Bench Tools

- `revenant-bench serial list`: Lists `/dev/ttyUSB*`, `/dev/ttyACM*`, and `/dev/ttyS*` with USB VID:PID, likely chipset (FTDI, CH340/CH341, CP210x, PL2303, Arduino, ESP32 native USB), kernel driver, permissions, and whether your user can open the port. If blocked, it explains `sudo usermod -aG dialout "$USER"` and never recommends `chmod 666`.
- `revenant-bench serial monitor /dev/ttyUSB0 --baud 115200 --log session.log`: Uses `picocom` (preferred because it is ~40 KB and supports `--logfile` directly) or `minicom` as a fallback.
- `revenant-bench usb list`: Reads `/sys/bus/usb/devices/*` (with `lsusb` fallback) to display VID:PID, vendor, product, class, and link speed.

---

## Curated Component & SMD Marking Lookup

```bash
revenant-bench part LM358
revenant-bench part IRF540N
revenant-bench smdmark 1AM
```

- **Curated database**: Factual ratings and **package-specific** pinouts for common 74xx/CD40xx logic, NE555, op-amps/comparators, linear/LDO regulators, BJTs, MOSFETs, diodes, optocouplers, and USB-UART chips.
- **SMD marking ambiguity**: `smdmark` returns all plausible matches and warns you to verify package pin count and junctions before replacing a part.
- **Pattern decode**: Explains standard family prefixes (`74HC`, `74HCT`, `74LS`, `CD40`, `78xx`, `79xx`) and flags manufacturer-specific suffixes as unreliable without a datasheet.

---

## Local PDF Datasheet Indexer & Citation Rules

Place your own PDF datasheets in `~/Datasheets/` and index them locally with `pdftotext` and SQLite FTS5:

```bash
revenant-bench datasheet add ~/Datasheets/lm358.pdf --tag LM358
revenant-bench datasheet search "common-mode"
revenant-bench datasheet list
```

- Revenant never downloads or uploads datasheets silently.
- Scanned PDFs with no text layer are detected and refused honestly with an OCR notice.
- The `electronics` persona must cite `[curated database]`, `[user datasheet index: filename page N]`, or `[pattern decode]`, and never invent pinouts or ratings.

---

## Formulas Reference & Bench Notes

```bash
revenant-bench formulas op-amp
revenant-bench note add "5V rail ripple measured 45mVpp" --tag psu-repair
revenant-bench note search ripple
revenant-bench note export psu-repair --out ~/psu-repair.md
```

---

## Interactive Bench Mode in `revenant-agent` (`/bench`)

Type `/bench` inside `revenant-agent` to switch into interactive Bench Mode (`bench> `). While in Bench Mode, you type short commands with no slash required:

```text
revenant-agent> /bench
bench> cap 102          # 1000 pF | 1 nF | 0.001 uF
bench> cap 100n         # 100000 pF | 100 nF | 0.1 uF (3-digit code: 104)
bench> resistor red red brown gold
bench> smd 472
bench> ohms 12V 20mA
bench> divider 12V 10k 10k
bench> led 5V 2V 20mA
bench> part NE555
bench> smdmark A7
bench> formulas 555
bench> serial list
bench> /bench status    # Bench mode, electronics pack, serial ports, datasheet count
bench> /bench help      # Full bench command list without leaving bench mode
bench> exit             # Return to normal revenant-agent prompt (or quit, /exit, Ctrl+C)
```

- Unknown input in Bench Mode is never sent silently to the language model. Instead, `revenant-agent` suggests the closest matching bench commands and offers to let you exit to ask the Electronics AI persona explicitly.
- Slash forms (`/cap 102`, `/part NE555`, `/formulas 555`) continue to work both inside and outside Bench Mode.

---

## Slash Commands in `revenant-agent`

Inside `revenant-agent`, you can run `/bench`, `/ohms`, `/resistor`, `/smd`, `/cap`, `/divider`, `/led`, `/trace`, `/serial`, `/usb`, `/part`, `/chip`, `/component`, `/pinout`, `/smdmark`, `/formulas`, `/datasheet`, and `/note` with tab completion and `/help` entries.
