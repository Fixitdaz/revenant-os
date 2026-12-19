# Electronics Bench Suite (`revenant-bench`) **[Beta Channel]**

> **Channel Notice:** `revenant-bench` and interactive bench mode are currently in the **Beta Channel** (`sudo revenant-update --beta`).

All `revenant-bench` calculators and lookups are deterministic Python tools running offline. The language model explains concepts; the calculator handles the maths.

## Interactive Bench Mode (`/bench`)

Type `/bench` inside `revenant-agent` to switch to the `bench>` prompt where bare commands work without a leading slash:

```text
bench> cap 102
bench> resistor red red brown gold
bench> smd 472
bench> ohms 12V 20mA
bench> divider 12V 10k 10k
bench> led 5V 2V 20mA
bench> part NE555
bench> smdmark A7
bench> formulas 555
bench> serial list
```

Type `exit`, `quit`, or press `Ctrl+C` to leave bench mode and return to `revenant-agent`.

## Key Features

- **Calculators**: 4/5/6-band resistor colour codes (both directions, E12/E24/E96 nearest), SMD 3/4-digit/R/EIA-96, expanded capacitor codes (ceramic, tolerance, voltage, electrolytic, tantalum, reverse lookup, pF/nF/uF conversions), Ohm's law, loaded/unloaded voltage dividers, LED series resistor + power margin, series/parallel R & C, IPC-2221 PCB trace width, dB/dBm/dBW, frequency/wavelength/antenna lengths, LC reactance/resonance, and battery runtime.
- **Component & SMD Lookup (`/part`, `/chip`, `/pinout`, `/smdmark`)**: Curated local database (`74xx`, `CD40xx`, `NE555`, op-amps, `78xx`/`LM317`/`AMS1117` regulators, transistors/MOSFETs, diodes) with package-specific pinouts and explicit SMD ambiguity warnings when multiple parts share a marking code.
- **PDF Datasheet Indexer (`/datasheet`)**: Indexes your own local PDFs with `poppler-utils` + SQLite FTS5 and cites filename + page number. Scanned PDFs with no text layer are reported honestly as needing OCR.
- **Serial, USB & Bench Notes (`/serial`, `/usb`, `/note`)**: Lists USB-serial adapters (`FTDI`, `CH340`, `CP210x`, `PL2303`), checks `dialout` group permissions without insecure `chmod 666`, and saves timestamped Markdown bench notes locally.
