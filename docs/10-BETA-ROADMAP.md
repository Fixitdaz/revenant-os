# Revenant OS Beta Roadmap

This document tracks the beta architecture for Revenant OS: **Core plus Optional Packs**. The goal is to keep the base ISO lean and fast on Panasonic Toughbook CF-52 hardware while letting you add and remove role-specific suites cleanly.

---

## Architectural Principle

Every new suite adds download time and SquashFS size. Because ISO-9660 has a 4.0 GiB single-file limit, Revenant OS separates the **lean base system** from **optional role packs**:

- **Base ISO**: Linux 6.1, XFCE + i3, local `Qwen2.5-Coder-1.5B` via `llama-server`, Whisper STT, Piper TTS, OpenViking memory, `revenant-agent`, Bugalugs Online (`https://muse.ai`), `revenant-packs`, `revenant-first-run`, and `revenant-update`.
- **Optional Packs**: Installed only when you choose them, with download and disk sizes shown before confirmation, SHA-256 checksum verification, and clean removal.

---

## Phase Status

| Phase | Scope | Status |
| :--- | :--- | :--- |
| **Phase 1** | Pack manager (`revenant-packs`), First-run setup wizard (`revenant-first-run`), Ham & Model OTA gating, Pack persona loader | **Implemented on `beta` (testing)** |
| **Phase 2** | Electronics Bench Suite (deterministic calculators, USB serial ID, curated part/SMD DB, formulas, datasheet indexer, bench notes, skill pack) | **Implemented on `beta` (testing)** |
| **Phase 3A** | Health, Security, Model Manager & Bugalugs Handoff (`revenant-health`, `revenant-security`, `revenant-models`, `security` pack, `~/Bugalugs-Outbox`/`Inbox`) | **Implemented on `beta` (testing)** |
| **Phase 3B** | Field Tools, Accessibility Pack, Backup & Rescue (`revenant-field`, `orca`/dyslexia pack, USB backup, sanitised bugreport) | Implemented (Beta WSL tested) |
| **Phase 4** | Release Engineering (checksummed OTA, minisign verification path, SSH new-install default, SBOM, build records, VM checklist, release drafts, wiki drafts) | 4A & 4B Implemented (Beta WSL tested) |

---

## Phase 1 Decisions Implemented

1. **Ham OTA Gating**: `sudo revenant-update` no longer installs heavy Ham APT packages (`wsjtx`, `fldigi`, `direwolf`, `gqrx-sdr`, `chirp`, `gpsd`, `chrony`) unless the `ham` pack is installed. `/usr/local/bin/ham`, `/ham` persona, and the `amateur-radio-ham` skill remain lightweight in the base system.
2. **Model Download Gating**: `sudo revenant-update` no longer downloads the 2.1 GB `Qwen2.5-Coder-3B` model silently. Machines under 6 GB RAM keep `Qwen2.5-Coder-1.5B`. Machines with 6 GB RAM or more only download `3B` if you confirm interactively or saved `3b` in the first-run wizard. Existing `3B` models are always preserved.
3. **Accessibility Honesty**: The first-run wizard toggles XFCE large text (`120 DPI`), high contrast, and voice-first mode immediately, and states clearly that Orca screen reader and dyslexia-friendly fonts are not in the base ISO (they will arrive in the Phase 3 Accessibility pack).

---

## Base ISO Size Audit (Build 21.2 Baseline - Record Only)

Measured from `revenant_os_1.1_build21.2.iso`:

- **ISO Size**: `3.5 GB` (`3,713,144,832` bytes)
- **SquashFS (`live/filesystem.squashfs`)**: `3.4 GB` (~600 MB headroom under the 4.0 GiB ISO-9660 limit)
- **Total dpkg packages**: `1,425` (`4,639.3 MB` unpacked)

### Trim Candidates Recorded for Future Tested Cleanup

No base packages were removed in Phase 1. Each candidate below must be proven unused and removed in a separate tested change:

| Candidate | Unpacked Size | Notes & Dependencies |
| :--- | :--- | :--- |
| `vivaldi-stable` | `454.5 MB` | Default graphical browser and Bugalugs Online app-mode host. Keep unless replaced by a lighter Chromium-family browser. |
| `bitwarden` | `394.9 MB` | Electron desktop app (`/opt/Bitwarden/`). Heavy for 4 GB Toughbooks; candidate to move into an optional Security pack alongside `keepassxc`. |
| `nodejs` (dpkg) + `/opt/node/bin/node` | `187.3 MB` + `119.1 MB` | Duplicate Node.js runtimes. `omniroute` uses one Node runtime; prove which binary is active and remove the duplicate. |
| `libreoffice-*` (`core`, `common`, `writer`, `calc`) | `~239 MB` | Full office suite in the base ISO. Candidate for an optional Office/Small Business pack. |
| `gcc-12`, `g++-12`, `cpp-12` | `~135 MB` | Native C/C++ compiler toolchain. Candidate to move into a Developer/Maker pack if no base DKMS/build step needs it at runtime. |
| `pocketsphinx-en-us` & `libflite1` | `36.1 MB` + `26.9 MB` | Appears unused because Revenant OS uses `whisper.cpp` and `piper`. Verify zero runtime callers before removing. |
| `vlc-l10n` | `42.1 MB` | Extra localization files for VLC; candidate for locale trimming. |
| `libwireshark16` / `wireshark` | `108.3 MB` | Network packet analyzer; candidate to move into the optional `sysadmin` pack. |

---

## Upcoming Phases Overview

- **Phase 2 (Electronics Bench Suite)**: Deterministic Python calculators (4/5/6-band resistor, SMD/EIA-96, capacitor, Ohm's law, divider, LED, PCB trace width, dB/wavelength), USB serial chipset ID, PDF datasheet indexer, bench notes, `/ohms` `/resistor` `/smd` `/cap` `/divider` `/led` `/trace` `/serial` `/datasheet` commands, and unit tests.
- **Phase 3 (Field, Health & Trust Suites)**: Hardware health dashboard (`/hw`), offline OpenStreetMap tiles, GPS/Maidenhead/first-aid/solar runtime tools, security & privacy dashboard, USB backup + sanitised bug-report bundle, Accessibility pack (Orca + dyslexia fonts), model manager with tok/s benchmark, and `~/Bugalugs-Outbox` / `~/Bugalugs-Inbox` handoff folders.
- **Phase 4 (Release Engineering)**: Signed/checksummed OTA, ISO and pack SHA256 files, SBOM, repeatable VM test checklist, ISO size budget enforcement, and release notes.
