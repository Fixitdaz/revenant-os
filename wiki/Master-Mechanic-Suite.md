# Master Mechanic Suite

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## What It Does

Combines an offline 28,220+ OBD-II/OEM DTC database, private Bring-Your-Own-Manual PDF indexer, and optional online vehicle lookups. Install the optional `mechanic` pack (`can-utils`, `sqlite3`, `poppler-utils`, ~8 MB DL / ~22 MB disk) for SocketCAN and PDF tooling.

## How to Open It

Run `ai-mechanic` in a terminal or type `/mechanic` inside `revenant-agent`.

## Commands: Offline vs. Online

- **Offline (`/dtc`, `/manual`)**:
  - `/dtc P0420` (searches `/usr/share/revenant/automotive/dtc_codes.db` and `obdex_generic.json`)
  - `/manual import ~/Workshop-Manuals/manual.pdf tag`
  - `/manual search "head bolt torque"`, `/manual list`, `/manual delete <tag>`
- **Online (`/mot`, `/vin`, `/recall`, `/tsb`, `/charm`)**:
  - `/mot <UK_REG>` (UK DVSA MOT API; configure with `/mot setup`)
  - `/vin <17_CHAR_VIN>`, `/recalls <make> <model> <year>`, `/tsb` (NHTSA API)
  - `/charm` (`/charm config`, `/charm fetch`) (Operation CHARM connector)

## Files & Folders

- DTC databases: `/usr/share/revenant/automotive/`
- Private manuals & index: `~/Workshop-Manuals/` and `~/.revenant/manuals.db`
