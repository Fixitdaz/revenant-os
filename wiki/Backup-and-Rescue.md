# Backup, Rescue & Sanitised Bug Reports **[Beta Channel]**

> **Channel Notice:** `revenant-backup`, `revenant-bugreport`, and the `rescue` pack are currently in the **Beta Channel** (`sudo revenant-update --beta`).

## USB Backup Wizard (`revenant-backup usb` / `/backup usb`)

Backs up your `~/Documents`, bench notes, datasheets, `~/.config/revenant`, and `~/Bugalugs-Outbox` / `~/Bugalugs-Inbox` to a USB drive:
- Calculates total size and checks target free space before copying
- Requires typing the target folder name to confirm
- Generates `SHA256SUMS.txt`, verifies every copied file, and writes `RESTORE-INSTRUCTIONS.txt` onto the USB drive

## Rescue Pack (`rescue`)

Install `testdisk`, `gddrescue`, `smartmontools`, and `partclone` (`~2 MB` download / `~7 MB` installed):

```bash
sudo revenant-packs install rescue
revenant-backup rescue-info
```

`revenant-backup rescue-info` inspects disks and tools read-only. `revenant-backup image <source> <dest>` requires typing the destination filename to confirm and refuses writing directly to `/dev/*` without `--allow-block-write`.

## Sanitised Bug Reports (`revenant-bugreport` / `/bugreport`)

Collects OS version, pack state, recent OTA logs, and hardware health while stripping:
- Your username and `/home/<user>` paths
- Non-loopback IPv4 addresses
- `Bearer` tokens, API keys (`sk-...`, `ghp_...`), cookies, and password values

`revenant-bugreport` prints the exact sanitised report to your screen first so you can review every line before choosing whether to save it. Nothing is ever sent automatically.
