# Contributing to Revenant OS

Thank you for helping improve Revenant OS. Please follow these rules so builds stay lean, deterministic, and safe on Panasonic Toughbook CF-52 hardware.

## Workflow

1. **Work on the `beta` branch** (or fork from `beta`). Never push directly to `main`.
2. **Ask before large changes**, especially anything that adds packages over 25 MB to the base ISO. Role-specific suites belong in optional packs (`packs/manifests/*.json`).
3. **Keep `version.json` unchanged** unless a release bump is explicitly approved.

## Coding & Documentation Rules

- **Headers**: Sign code headers as `Author: fixitdaztv` (or your contributor handle) with the current date.
- **Complete files**: Write complete, self-contained files with thorough comments.
- **Shell & Python**: Use `#!/usr/bin/env bash` with `set -euo pipefail` for shell scripts, and Python 3 for calculators, parsers, and indexers with unit tests.
- **Embedded Agent Parity**: `revenant-agent` is embedded in both `rebuild_iso.sh` and `tools/revenant-update`. Keep both copies byte-for-byte identical.
- **No secrets**: Never commit private keys, tokens, passwords, cookies, usernames, or local IP addresses.
- **Documentation prose**: Address the reader as `you` and `your` using clear, active voice with **no em dashes**.

## Building & Running Tests

Run the full automated verification suite inside Linux or WSL before opening a pull request:

```bash
bash tests/run_all_tests.sh
```

To rebuild the ISO on Debian/Ubuntu/WSL (`root` required):

```bash
sudo bash rebuild_iso.sh
```
