# Security Policy

## Supported Versions

| Version / Build | Status | Updates |
| :--- | :--- | :--- |
| **v1.2.0 (Build 22.0)** | Current Release Candidate | Full OTA + checksum verification (`OTA-SHA256SUMS`) |
| **v1.1.0 (Build 21.2)** | Skipped / Superseded | Upgrade to Build `22.0` via `sudo revenant-update` |
| **Earlier 1.1 builds** | End of life | Upgrade via `sudo revenant-update` or flash Build `22.0` |

## Reporting a Vulnerability

Please report security vulnerabilities **privately** rather than opening a public GitHub issue:
- Use **GitHub Private Vulnerability Reporting** (`Security` tab -> `Report a vulnerability` on `Fixitdaz/revenant-os`), or contact the maintainer via SourceForge private messaging (`fixitdaz`).

### What to Include
- Revenant OS version and build (`/etc/revenant/version.json`)
- Output of `revenant-verify check`
- Output of `revenant-security` (or a **sanitised** `revenant-bugreport` output; always inspect the preview before sharing)
- Clear steps to reproduce the issue offline or online

## Signing & Verification Key

- Release `minisign` public key location: `/etc/revenant/minisign.pub` (placeholder `/etc/revenant/minisign.pub.example` until the offline release key is published)
- Private signing keys are kept strictly offline by the maintainer and are never stored in git, the ISO, or OTA payloads.
