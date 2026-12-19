# Revenant OS v1.2.0 (Build 22.0) Release Notes

> [!NOTE]
> **Stable Release:** Version `1.2.0` (Build `22.0`) supersedes the unuploaded Build `21.2` release and ships all Phase 1 through Phase 4B features, signed with `minisign` (`RWT3xUijARr0+hTnVZLHmZtvEYyZgBtM2Wo0Z+/slml4Iqs4F0kC5CLd`). Split ISO volumes (`.001` + `.002`) are live on GitHub Releases; the single-file ISO upload to SourceForge awaits FRS restoration (Ticket #28595).

---

## What Is New

- **Bugalugs Online (`Super+B` / `/bugalugs`)**: Dedicated Meta Muse desktop window (`https://muse.ai`) running in an isolated Vivaldi profile, paired with an honest offline fallback to Revenant Local Agent (Offline) and an optional, off-by-default Tailscale bridge (`bugalugs-bridge`).
- **Core + Optional Packs (`revenant-packs`)**: Install, inspect, verify, and cleanly remove role packs (`ham`, `mechanic`, `electronics`, `sysadmin`, `security`, `field`, `accessibility`, `rescue`) with download and disk sizes shown before confirmation.
- **First-Run Setup Wizard (`revenant-first-run`)**: Keyboard-friendly 9-step GTK3 wizard (with terminal fallback and resume) covering roles, locale/units, voice/mic test, RAM-aware 1.5B vs. 3B local model choice, Bugalugs Online, privacy, and accessibility.
- **Electronics Bench Suite (`/bench`)**: Interactive bench mode (`bench>`) with deterministic calculators (4/5/6-band resistor, SMD & EIA-96, expanded capacitor codes, Ohm's law, divider, LED, PCB trace width, dB, frequency/wavelength, reactance, battery), curated component & ambiguous SMD marking lookup, searchable formulas, PDF datasheet indexer, USB/serial chipset ID, and bench notes.
- **Hardware Health, Security, Model Manager & Handoff**: `/health` 10-second dashboard with sanitised report export, `/security` firewall/ports/encryption/what-leaves-this-machine dashboard and confirmed file wipe, `/models` GGUF list & tok/s benchmark, and manual `~/Bugalugs-Outbox` / `~/Bugalugs-Inbox` folders.
- **Field, Accessibility, Backup & Rescue**: `/field` (offline Geofabrik maps via Viking, live GPS or honest unavailable state, Maidenhead grid & bearing, GTK3 torch & SOS strobe, offline first-aid reference, solar estimator, power save), `/a11y` (Orca, OpenDyslexic, large text, high contrast, sticky/slow keys, voice-first), `/backup` (SHA-256 verified USB backup with restore instructions and read-only rescue tools), and `/bugreport` (strips usernames, paths, IPs, and tokens with mandatory preview before save).
- **Release Engineering**: Checksum-verified OTA updates (`OTA-SHA256SUMS`), `revenant-verify` (`/verify`), automated SBOM (`revenant-sbom`), ISO size budget enforcement, build records (`revenant-build-record`), and minisign verification support.

## What Changed

- **MIT Licence Correction**: Root `LICENSE` updated from GPL-3.0 to MIT (`Copyright (c) 2026 fixitdaztv`) for Revenant OS original tools, scripts, and docs to match `README.md` and SourceForge. Upstream packages remain under their own licences.
- **Ham & Model OTA Gating**: `revenant-update` no longer installs heavy Ham APT packages unless the `ham` pack is installed, and no longer downloads the 2.1 GB 3B model silently on machines under 6 GB RAM.
- **New-Install SSH Default**: `openssh-server` remains installed on new ISOs but is disabled by default until you enable it in the wizard or `revenant-security ssh enable` (which configures key-only login, root login off, and UFW rate limiting). Existing OTA installs keep their current SSH settings untouched.

## Upgrade & Rollback Instructions

To upgrade an existing Revenant OS install to v1.2.0 Build 22.0:

```bash
sudo revenant-update --stable
revenant-verify check
```

To roll back immediately to your previous working snapshot (works offline):

```bash
sudo revenant-update --rollback
```

## Known Issues & What To Test

- **SourceForge FRS Upload**: Single-file ISO upload (`revenant_os_1.2_build22.0.iso`) to SourceForge is pending SourceForge Support Ticket #28595 (`Build 21.2` was skipped). Split volumes (`.001` + `.002`) are available on GitHub Releases with reassembly instructions and `SHA256SUMS.txt.minisig`.
- **Deferred Base Trims**: Duplicate `nodejs`, `pocketsphinx-en-us`, and `libflite1` remain in the base ISO until reverse dependencies are verified inside a live Debian 12 chroot/VM.
