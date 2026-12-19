# Revenant OS Optional Packs (`revenant-packs`)

Revenant OS uses a **Core plus Optional Packs** model. You get a lean, fast base system and install only the role suites you need.

---

## Available Phase 1 Packs

| Pack | Role | Est. Download | Est. Disk | Included Tools & Skills |
| :--- | :--- | :--- | :--- | :--- |
| `ham` | Ham Radio | ~95 MB | ~290 MB | `libhamlib-utils`, `rtl-sdr`, `direwolf`, `fldigi`, `wsjtx`, `gqrx-sdr`, `gpsd`, `gpsd-clients`, `chrony`, `chirp`, `dialout`/`plugdev` groups, `/ham` persona |
| `mechanic` | Mechanic | ~8 MB | ~22 MB | `can-utils`, `sqlite3`, `poppler-utils`, `automotive-obd2` skill, `/mechanic` persona |
| `electronics` | Electronics | ~22 MB | ~65 MB | `avrdude`, `esptool`, `minicom`, `picocom`, `sigrok-cli`, `pulseview`, `usbutils`, `electronics-repair` skill, `/electronics` persona |
| `sysadmin` | Sysadmin | ~14 MB | ~42 MB | `smartmontools`, `tcpdump`, `nmap`, `testdisk`, `gddrescue`, recovery/networking skills, `/sysadmin` persona |
| `security` | Security | ~18 MB | ~45 MB | `keepassxc`, `cryptsetup` local password vault and LUKS encryption tools |
| `field` | Field | ~5 MB | ~11 MB | `viking` offline maps, `gpsd`, `gpsd-clients` |
| `accessibility` | Accessibility | ~12 MB | ~58 MB | `orca` screen reader, `fonts-opendyslexic`, `speech-dispatcher`, `espeak-ng`, `xkbset` |
| `rescue` | Rescue | ~2 MB | ~7 MB | `testdisk`, `gddrescue`, `smartmontools`, `partclone` |

---

## Commands

Run `revenant-packs` from any terminal, or run `/packs` inside `revenant-agent`:

```bash
revenant-packs list                 # List all packs, sizes, and install status
revenant-packs info ham             # Show full details, APT packages, and checksum state
revenant-packs status               # Show installed packs and total pack disk footprint
sudo revenant-packs install ham     # Verify checksums, show sizes, confirm, and install
sudo revenant-packs remove ham      # Remove pack files, desktop entries, and persona cleanly
```

Inside `revenant-agent`:
```text
/packs
/packs list
/packs info electronics
```

---

## How Verification Works

1. **Manifest and File Checksums**: Before installing any pack, `revenant-packs` checks the manifest SHA-256 hash and every pack payload file hash against `/usr/share/revenant/packs/checksums.sha256`. If any hash is missing or does not match, installation stops with an error.
2. **APT Package Verification**: System `.deb` packages listed in a pack manifest are installed via `apt-get` using Debian's signed APT repositories and GPG keyring verification.
3. **No Silent Downloads**: `revenant-packs install` always prints download size, installed size, and package names and waits for confirmation unless you pass `--yes`.

---

## Offline Use, OTA Updates, and Rollback

- Once installed, packs work completely offline.
- Pack state is stored in `/var/lib/revenant/packs/state.json`, and pack persona registrations live in `/usr/share/revenant/packs/personas/*.json`.
- `sudo revenant-update` preserves your installed pack state, gates Ham APT upgrades behind `revenant-packs is-installed ham`, and snapshots pack manifests and `state.json` for `sudo revenant-update --rollback`.
- Removing a pack deletes only that pack's tracked files, desktop entries, and persona registration. It never removes base system files or packages used by another installed pack.
