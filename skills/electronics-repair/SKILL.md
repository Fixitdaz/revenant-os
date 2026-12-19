---
name: electronics-repair
description: Expert electronics repair, deterministic bench calculators, component/SMD lookup, and board-level troubleshooting cheat sheet.
---

# Electronics Repair & Bench Cheat Sheet

Use deterministic bench tools (`revenant-bench`, `/bench` interactive mode, or `/ohms`, `/resistor`, `/smd`, `/cap`, `/divider`, `/led`, `/trace`, `/part`, `/smdmark`, `/formulas`, `/datasheet`, `/note`) for calculations and part lookups instead of guessing arithmetic or pinouts.

In `revenant-agent`, type `/bench` to enter `bench> ` mode and run bare commands without a slash (for example `cap 102` = `1 nF`, `ohms 12V 20mA`, `divider 12V 10k 10k`, `led 5V 2V 20mA`, `part NE555`, `smdmark A7`). Type `exit`, `quit`, `/exit`, or press `Ctrl+C` to return to the normal agent prompt.

---

## 1. Safety Rules (Read First)

- **Mains Voltage**: Use an isolation transformer when probing mains-powered boards. Keep one hand clear of chassis ground.
- **Charged Capacitors**: Always discharge bulk or high-voltage capacitors through a power resistor (e.g. `1k ohm 2-5 W`) and verify `< 2 V` with a multimeter before touching or measuring. Never short terminals with a screwdriver.
- **Lithium Batteries**: Inspect Li-Ion/LiPo cells for swelling, dents, or heat. Never puncture or charge damaged cells; keep a sand bucket nearby.
- **Component Power Limits**: Size LED and divider resistors with at least a `2x` wattage safety margin (`P_rating >= 2 * I^2 * R`).

---

## 2. Resistor Colour Codes & E-Series

| Colour | Digit | Multiplier | Tolerance | TCR (6-band) |
| :--- | :---: | :--- | :--- | :--- |
| Black | 0 | x1 | - | 250 ppm/K |
| Brown | 1 | x10 | +/-1% | 100 ppm/K |
| Red | 2 | x100 | +/-2% | 50 ppm/K |
| Orange | 3 | x1k | - | 15 ppm/K |
| Yellow | 4 | x10k | - | 25 ppm/K |
| Green | 5 | x100k | +/-0.5% | 20 ppm/K |
| Blue | 6 | x1M | +/-0.25% | 10 ppm/K |
| Violet | 7 | x10M | +/-0.1% | 5 ppm/K |
| Grey | 8 | x100M | +/-0.05% | 1 ppm/K |
| White | 9 | x1G | - | - |
| Gold | - | x0.1 | +/-5% | - |
| Silver | - | x0.01 | +/-10% | - |

- **E12**: `1.0, 1.2, 1.5, 1.8, 2.2, 2.7, 3.3, 3.9, 4.7, 5.6, 6.8, 8.2`
- **E24**: Adds `1.1, 1.3, 1.6, 2.0, 2.4, 3.0, 3.6, 4.3, 5.1, 6.2, 7.5, 9.1`

---

## 3. SMD Resistor & Capacitor Codes

- **3-digit / 4-digit SMD**: First 2 (or 3) digits + zero count (`103 = 10k`, `4702 = 47k`).
- **R-notation**: `R` is decimal (`4R7 = 4.7 ohm`, `0R22 = 0.22 ohm`).
- **EIA-96**: 2-digit E96 index (`01..96`) + multiplier letter (`01C = 10k +/-1%`). Run `/smd 01C`.
- **Ceramic Capacitor Codes**: First 2 digits + zero count in **pF** (`104 = 100 nF`, `472 = 4.7 nF`). Trap multipliers: `8 = x0.01 pF`, `9 = x0.1 pF`.
- **Tolerance Letters**: `B (+/-0.1 pF), C (+/-0.25 pF), D (+/-0.5 pF), F (+/-1%), G (+/-2%), J (+/-5%), K (+/-10%), M (+/-20%), Z (+80/-20%)`.
- **Tantalum Polarity**: Stripe marks **POSITIVE (+)**. **Electrolytic Polarity**: Stripe marks **NEGATIVE (-)**.

---

## 4. Core Bench Formulas (Run `/formulas` or `/bench`)

- **Ohm's Law & Power**: `V = I * R`, `P = V * I = I^2 * R = V^2 / R` -> `/ohms --v 12 --r 470`
- **Voltage Divider**: `Vout = Vin * R2 / (R1 + R2)` -> `/divider --vin 12 --vout 3.3`
- **LED Series Resistor**: `R = (Vs - N * Vf) / If` -> `/led --vs 12 --vf 2.0 --if 15m`
- **PCB Trace Width (IPC-2221)**: `I = k * dT^0.44 * A^0.725` -> `/trace 2A`

---

## 5. Component & SMD Marking Lookup Rules

- Run `/part <name>` (curated DB + user datasheet index + pattern decode) and `/smdmark <code>`.
- **SMD Marking Ambiguity Warning**: Different manufacturers reuse the same 2-to-3-character SOT-23/SOD markings. Never assume one match is certain; verify pin count, package, and in-circuit diode/transistor junctions with a multimeter.
- **Citation Rule**: Always cite `[curated database]`, `[user datasheet index: filename page N]`, or `[pattern decode]`. Never invent pinouts or absolute maximum ratings.

---

## 6. Board-Level Diagnostic Flow

1. **Visual Check**: Inspect for corrosion, burnt traces, cracked solder joints, and bulged electrolytics.
2. **Unpowered Rail Shorts**: Measure resistance to GND on main DC-in and inductor outputs (note: low-voltage CPU/GPU rails naturally read `1-15 ohm`).
3. **Current-Limited Power-Up**: Start with bench PSU current limit at `100-200 mA` for logic boards.
4. **Serial / USB Debug**: Run `/serial list` and `/usb list` to identify FTDI, CH340, CP210x, PL2303, or ESP32 ports.
