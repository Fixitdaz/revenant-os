# Updates and Rollback (`revenant-update`)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## Stable vs. Beta Channels

- **Stable (`sudo revenant-update` or `--stable`)**: Tracks verified public releases on `main`.
- **Beta (`sudo revenant-update --beta`)**: Tracks experimental beta builds on `beta`.

## Checksum-Verified OTA & Signature Status

`revenant-update` downloads updates to temporary files and verifies SHA-256 checksums against `OTA-SHA256SUMS` before replacing live files or executing a self-update. Large model and binary downloads use `.part` files with `-C -` resume.
- If a file fails SHA-256 verification, `revenant-update` refuses it and leaves your existing working file untouched.
- If a detached `OTA-SHA256SUMS.minisig` signature is published, `revenant-update` and `revenant-verify` verify it against `/etc/revenant/minisign.pub`; when missing, they report `UNSIGNED` plainly.
- Check installed files at any time with `revenant-verify check` (or `/verify` in `revenant-agent`).

## Offline Rollback

Every OTA run snapshots your previous scripts, docs, pack state, and version manifest to `/var/backups/revenant-ota/latest`. To restore cleanly offline:

```bash
sudo revenant-update --rollback
```

## Model & Ham Pack OTA Gating

- **Ham OTA Gating**: `revenant-update` only installs or upgrades heavy Ham APT packages (`wsjtx`, `fldigi`, `direwolf`, `gqrx-sdr`, `chirp`) if the `ham` pack is installed.
- **Model Download Gating**: Machines under 6 GB RAM keep `Qwen2.5-Coder-1.5B` and never download the 2.1 GB `3B` model silently. Machines with 6 GB RAM or more only download `3B` if you confirm or saved `3b` in `revenant-first-run` / `revenant-models`.
