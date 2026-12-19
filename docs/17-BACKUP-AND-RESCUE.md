# Revenant OS Backup, Rescue & Sanitised Bug Reports

`revenant-backup` and `revenant-bugreport` help you back up field work to USB, inspect disks safely, and collect sanitised diagnostics without leaking personal data.

## USB Backup Wizard

`revenant-backup usb` calculates the total size of your documents, bench notes, datasheets, Revenant configuration, and Bugalugs handoff folders, checks free space on the USB drive, and asks you to type the target folder name to confirm:

```bash
revenant-backup usb
revenant-backup usb --target /media/user/USB_DRIVE
```

Every USB backup writes:
- `SHA256SUMS.txt` and verifies all copied files against it
- `RESTORE-INSTRUCTIONS.txt` with exact copy-back commands

## Rescue Pack & Read-Only Defaults

To install `testdisk`, `gddrescue`, `smartmontools`, and `partclone` (~2 MB download / ~7 MB installed):

```bash
sudo revenant-packs install rescue
```

Check connected drives and available rescue tools read-only:

```bash
revenant-backup rescue-info
```

Create a fault-tolerant disk or partition image from a read-only source (requires typing the destination filename to confirm, and refuses `/dev/*` targets unless `--allow-block-write` is passed explicitly):

```bash
revenant-backup image /dev/sdb /media/user/USB_DRIVE/sdb.img
```

## Sanitised Bug Reports

`revenant-bugreport` (or `/bugreport` in `revenant-agent`) gathers OS version, pack state, recent OTA logs, and hardware health while stripping:
- Your username and `/home/<user>` paths
- Non-loopback IPv4 addresses
- `Bearer` tokens, API keys (`sk-...`, `ghp_...`), cookies, and password/secret values

It prints the full sanitised report to your screen first so you can inspect every line before choosing whether to save it to disk. Nothing is ever transmitted automatically.
