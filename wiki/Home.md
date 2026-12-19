# REVENANT OS (v1.2.0 Build 22.0)

<div align="center">

<a href="https://sourceforge.net/projects/revenant-os/">
  <img src="https://raw.githubusercontent.com/Fixitdaz/revenant-os/main/docs/assets/sourceforge_rising_star_dark.png" alt="SourceForge Rising Star Award" width="140" />
</a>

### Winner of the SourceForge Rising Star Award
*Recognized among 500,000+ open-source projects for milestone downloads and community engagement.*

</div>

> **Sovereign, Local-First Agentic AI Linux Operating System for Panasonic Toughbooks & Field Laptops**

[![SourceForge Rising Star](https://img.shields.io/badge/SourceForge-Rising_Star_Award_Winner-gold?style=for-the-badge&logo=sourceforge)](https://sourceforge.net/projects/revenant-os/)
[![Build Status](https://img.shields.io/badge/build-1.2_Build_22.0_Release_Candidate-00f0ff?style=for-the-badge&logo=linux)](https://github.com/Fixitdaz/revenant-os/releases)
[![Download ISO](https://img.shields.io/badge/SourceForge-Download_Full_ISO_(3.46_GiB)-orange?style=for-the-badge&logo=sourceforge)](https://sourceforge.net/projects/revenant-os/files/latest/download)
[![Target](https://img.shields.io/badge/Hardware-Panasonic_Toughbook_CF--52-ff007f?style=for-the-badge)](https://github.com/Fixitdaz/revenant-os)
[![Base](https://img.shields.io/badge/Kernel-Linux_6.1_Debian_Bookworm-purple?style=for-the-badge&logo=debian)](https://github.com/Fixitdaz/revenant-os)
[![License](https://img.shields.io/badge/License-MIT_(Original_Work)-green?style=for-the-badge)](https://github.com/Fixitdaz/revenant-os/blob/main/LICENSE)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

---

## Download & Verification Notice (v1.2.0 Build 22.0)

Build `21.2` is skipped. **v1.2.0 (Build 22.0)** is the current release candidate (uploaded to SourceForge once FRS Ticket #28595 is restored, and available via GitHub Releases split volumes `.001` + `.002`). Each download link is published only after that file is uploaded and mirror-verified.

Verify your ISO before flashing a USB drive:

```bash
sha256sum -c SHA256SUMS.txt
```

Verify the detached `minisign` signature with the public key shipped in the OS (`/etc/revenant/minisign.pub`):

```bash
minisign -Vm SHA256SUMS.txt -P RWT3xUijARr0+hTnVZLHmZtvEYyZgBtM2Wo0Z+/slml4Iqs4F0kC5CLd
```

---

## What Is New in v1.2.0 (Build 22.0 - Beta Until Uploaded)

> [!IMPORTANT]
> Features below are marked **Beta** until the v1.2.0 Build 22.0 ISO is uploaded. Test them now with `sudo revenant-update --beta`.

### New Commands in Plain View (Beta)

- `revenant-verify check`: Verify installed Revenant OS files against `OTA-SHA256SUMS` and detached `minisign` signatures using the public key shipped in the OS (`/etc/revenant/minisign.pub`).
- `revenant-sbom`: Generate the Software Bill of Materials (`SBOM.md`, `sbom-spdx.json`, `LICENCE-SUMMARY.md`).
- `revenant-build-record`: Record build inputs, package/model checksums, and reproducibility info.
- `/bench`: Enter deterministic Electronics Bench Mode inside `revenant-agent`.
- `/health`: View the 10-second Toughbook hardware & SMART health dashboard.
- `/security`: Inspect UFW, listening ports, SSH state (disabled by default on new installs; key-only + UFW rate limit when enabled), what leaves this machine, and confirmed file wipe.
- `/models`: List, benchmark, select, download, or delete local GGUF models.

### Beta Feature Highlights

- **Bugalugs Online (`Super+B`)** *(Beta)*: Dedicated Meta Muse interface at `https://muse.ai` in an isolated Vivaldi profile, with honest fallback to `Revenant Local Agent (Offline)` and optional `bugalugs-bridge` Tailscale setup.
- **Core + Optional Packs (`revenant-packs`)** *(Beta)*: Keep the base ISO lean and install/remove `ham`, `mechanic`, `electronics`, `sysadmin`, `security`, `field`, `accessibility`, and `rescue` packs with sizes shown before confirmation.
- **First-Run Setup Wizard (`revenant-first-run`)** *(Beta)*: Keyboard-only 9-step setup for roles, locale, voice/mic test, RAM-aware model choice, privacy, SSH, and accessibility.
- **Field, Accessibility, Backup & Rescue (`/field`, `/a11y`, `/backup`, `/bugreport`)** *(Beta)*: Offline Geofabrik maps, live `gpsd` or honest unavailable state, GTK3 torch/SOS, first-aid reference, accessibility toggles, SHA-256 USB backup with restore instructions, and sanitised bug reports.
- **Guardrails & Security Defaults**: `/kamikaze` requires confirmation by default and typed `YES` for destructive commands (autonomous mode is opt-in). New ISO installs ship with UFW denying incoming traffic and `openssh-server` **disabled by default** (key-only + UFW rate limit when enabled); existing OTA upgrades keep their current SSH state.
- **Honest Local & Cloud Model Policy**: `Qwen2.5-Coder-1.5B` ships in the base ISO; `3B` downloads only with >= 6 GB RAM and your confirmation. Local mode sends nothing anywhere; OmniRoute `/cloud` and Bugalugs Online are optional and off until chosen.

---

## Operating Manual Pages

- [Installation](./Installation.md)
- [Command Reference](./Command-Reference.md) (complete index of every binary, slash command, and shortcut)
- [Bugalugs Online](./Bugalugs-Online.md)
- [Revenant Agent](./Revenant-Agent.md)
- [Voice (`Super+M`)](./Voice.md)
- [Optional Packs (`revenant-packs`)](./Packs.md)
- [Electronics Bench (`revenant-bench`)](./Electronics-Bench.md)
- [Amateur Radio Suite](./Amateur-Radio-Suite.md)
- [Master Mechanic Suite](./Master-Mechanic-Suite.md)
- [Health and Security](./Health-and-Security.md)
- [Local Models (`revenant-models`)](./Models.md)
- [Field Tools (`revenant-field`)](./Field-Tools.md)
- [Accessibility (`revenant-a11y`)](./Accessibility.md)
- [Backup and Rescue (`revenant-backup`, `revenant-bugreport`)](./Backup-and-Rescue.md)
- [Updates and Rollback (`revenant-update`, `revenant-verify`)](./Updates-and-Rollback.md)
- [Privacy and Licensing](./Privacy.md)
- [Desktop (XFCE and i3)](./Desktop.md)
- [Troubleshooting](./Troubleshooting.md)
- [FAQ](./FAQ.md)

## Repository Documentation (`docs/`)

- `01` Getting Started through `08` Amateur Radio Suite (`docs/01-*` to `docs/08-*`)
- `09` Bugalugs Online (`docs/09-BUGALUGS-ONLINE.md`)
- `10` Beta Roadmap (`docs/10-BETA-ROADMAP.md`)
- `11` Optional Packs (`docs/11-PACKS.md`)
- `12` First-Run Wizard (`docs/12-FIRST-RUN.md`)
- `13` Electronics Bench (`docs/13-ELECTRONICS-BENCH.md`)
- `14` Health & Security (`docs/14-HEALTH-AND-SECURITY.md`)
- `15` Field Tools (`docs/15-FIELD-TOOLS.md`)
- `16` Accessibility (`docs/16-ACCESSIBILITY.md`)
- `17` Backup & Rescue (`docs/17-BACKUP-AND-RESCUE.md`)
- `18` Release Engineering (`docs/18-RELEASE-ENGINEERING.md`)
- `19` VM & Hardware Test Checklist *(Maintainer doc)* (`docs/19-VM-TEST-CHECKLIST.md`)
- `20` Release & Upload Plan *(Maintainer doc)* (`docs/20-RELEASE-PLAN.md`)

## Channels & Licence

- **Stable (`sudo revenant-update --stable`)**: Tracks verified public releases (`main` branch, v1.2.0 Build 22.0).
- **Beta (`sudo revenant-update --beta`)**: Tracks experimental builds on `beta` for testing upcoming changes.
- **License**: Revenant OS original configs, scripts, tools, and docs are **MIT licensed (`Copyright (c) 2026 fixitdaztv`)**; upstream Linux kernel, Debian packages, firmware, and third-party apps keep their respective licences. See [Privacy](./Privacy.md).
