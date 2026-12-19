# Optional Role Packs (`revenant-packs`) **[Beta Channel]**

> **Channel Notice:** `revenant-packs` is currently in the **Beta Channel** (`sudo revenant-update --beta`) and ships in the upcoming new-year release.

Revenant OS uses a **Core plus Optional Packs** model to keep the base ISO lean under the 4.0 GiB ISO-9660 limit while giving you specialized tools only when you ask for them.

## Pack Manager Commands

```bash
revenant-packs list
revenant-packs info electronics
revenant-packs status
sudo revenant-packs install electronics
sudo revenant-packs remove electronics
```

- Every `install` prints download and installed disk sizes and asks for confirmation before downloading anything.
- Pack manifests and shipped assets are verified against `packs/checksums.sha256`. Any mismatch is refused.
- Removing a pack cleans up its registered files, desktop entries, and persona without disturbing the base system or other packs.

## Available Packs

| Pack | Download Size | Installed Size | Key Contents |
| :--- | ---: | ---: | :--- |
| `ham` | ~95 MB | ~290 MB | `wsjtx`, `fldigi`, `direwolf`, `rtl-sdr`, `gqrx-sdr`, `chirp`, `gpsd`, `chrony` |
| `mechanic` | ~8 MB | ~22 MB | `can-utils`, `sqlite3`, `poppler-utils`, offline DTC DBs & manual indexer |
| `electronics` | ~22 MB | ~65 MB | `avrdude`, `esptool`, `picocom`, `sigrok-cli`, `pulseview`, `usbutils`, curated part DB |
| `sysadmin` | ~14 MB | ~42 MB | `smartmontools`, `tcpdump`, `nmap`, `iperf3`, `ethtool`, `nvme-cli` |
| `security` | ~18 MB | ~45 MB | `keepassxc`, `cryptsetup` |
| `field` | ~5 MB | ~11 MB | `viking` offline maps, `gpsd`, `gpsd-clients` |
| `accessibility` | ~12 MB | ~58 MB | `orca` screen reader, `fonts-opendyslexic`, `speech-dispatcher`, `espeak-ng`, `xkbset` |
| `rescue` | ~2 MB | ~7 MB | `testdisk`, `gddrescue`, `smartmontools`, `partclone` |
