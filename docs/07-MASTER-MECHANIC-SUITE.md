# Master Mechanic & Diagnostic Suite (Build 21.1)

Revenant OS includes an integrated, zero-guesswork automotive diagnostic suite built directly into `revenant-agent`—combining **offline fault code databases**, **official government APIs**, and a **private workshop manual indexer** for your own Haynes or OEM manuals.

Switch to the automotive diagnostic persona anytime with:
```text
/mechanic
```

---

## 1. Offline 28,220+ OBD-II & OEM Fault Code Database (`/dtc`)

During `sudo revenant-update`, Revenant OS automatically downloads and stores two open-source diagnostic databases in `/usr/share/revenant/automotive/`:
- `dtc_codes.db` (`Wal33D/dtc-database`): **28,220+ OBD-II & manufacturer-specific codes** across 33+ brands (SQLite).
- `obdex_generic.json` (`foerbsnavi/OBDex`): **9,500+ generic SAE J2012 codes** (CC0 Public Domain fallback).

### Usage (100% Offline)
```text
/dtc P0420
/dtc P1336 peugeot
```
- Looks up the exact definition offline and injects the result directly into the agent's context so the `mechanic` persona can walk you through diagnostic steps without hallucinating code meanings.
- During autonomous troubleshooting, the agent can also invoke `[DTC: P0420]` on its own.

---

## 2. Official NHTSA Public-Domain APIs (`/vin`, `/recalls`, `/tsb`)

When connected to the internet (no API key required):
- **Decode a 17-character VIN (NHTSA vPIC)**:
  ```text
  /vin 1HGCM82633A004352
  ```
  Returns model year, make, model, trim, body class, engine cylinders, displacement, fuel type, drive type, and plant country.
- **Check Official Recalls & Defect Complaints**:
  ```text
  /recalls honda accord 2013
  /tsb peugeot 207 2009
  ```
  Pulls official manufacturer safety recalls (with component, summary, and remedy) and recurring owner defect complaints straight from `api.nhtsa.gov`.

---

## 3. Official UK DVSA MOT History API (`/mot`)

Query full UK MOT test history, mileage readings, failure reasons, and advisories directly from the official UK Government DVSA database (`history.mot.api.gov.uk`).

### One-Time Free Setup
1. Register for free trade/developer API credentials under the Open Government Licence at:
   `https://documentation.history.mot.api.gov.uk/`
2. Inside `revenant-agent`, run:
   ```text
   /mot setup
   ```
   Enter your **Client ID**, **Client Secret**, **API Key (`X-API-Key`)**, and **OAuth2 Token URL**. Credentials are saved locally with strict `0600` permissions in `~/.revenant/dvsa_mot.json`.

### Querying a Vehicle
```text
/mot AB12CDE
```
Displays vehicle details (make, model, colour, fuel type, first used date) and the latest 5 MOT tests with advisories and failure items, while feeding the history into the agent for fault correlation.

---

## 4. Private "Bring Your Own Manual" Library (`/manual`)

To respect copyright on commercial workshop manuals (Haynes, Autodata, OEM shop manuals) while still letting you search your **own** legally purchased books digitally on your Toughbook, Revenant OS provides a **100% private, offline SQLite FTS5 indexer**.

Your personal manuals never leave your Toughbook and are never uploaded anywhere.

### How to Index & Search Your Manuals
1. Place your owned `.pdf`, `.txt`, or `.md` manuals into `~/Workshop-Manuals/` (created automatically by `revenant-update`).
2. Import a manual into `~/.revenant/manuals.db` (uses `pdftotext` from `poppler-utils`):
   ```text
   /manual import ~/Workshop-Manuals/peugeot-207-haynes.pdf peugeot-207
   ```
3. Search across your indexed manuals offline:
   ```text
   /manual search "head bolt torque"
   ```
   Matching sections are printed and automatically added to the agent's context!
4. Manage your library:
   ```text
   /manual list
   /manual delete peugeot-207
   ```
- The `mechanic` persona can also search your library autonomously using `[MANUAL: query]`.

---

## 5. Operation CHARM Connector (`/charm`)

Connect to the community **Operation CHARM** factory service manual archive (1982–2013) or point Revenant OS at your own self-hosted workshop NAS mirror:

```text
/charm                                      # Show current endpoint & P2P archive peer (charm.li:17471)
/charm config http://192.168.1.50:8080      # Point to a local self-hosted NAS / workshop mirror
/charm fetch <path_or_url>                  # Fetch a service page into agent context
```

---

## 6. Offline Field Skills (`/skills`)

Revenant OS bundles 8 specialized offline field skill packs in `/usr/share/revenant/skills/`, including:
- `automotive-obd2` — OBD-II DTC structure, ELM327 serial AT/PID commands, Linux `can-utils` (`candump`, `cansend`), and 12V/5V electrical test ranges.
- `data-recovery-forensics` — `ddrescue` imaging, `smartctl`, `testdisk`/`photorec`, `fsck`, and GRUB rescue.
- `field-networking-rf` — `nmcli`, `mmcli` (LTE/WWAN), USB-serial consoles (`picocom`/`screen`), `tcpdump`, and `gpsd`.
- `electronics-repair`, `linux-troubleshooting`, `pentest-commands`, `bash-defensive-patterns`, `planning-with-files`.

List or load any skill pack into your active session:
```text
/skills
/skill automotive-obd2
```
