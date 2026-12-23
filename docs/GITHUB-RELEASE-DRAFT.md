# GitHub Release & Repository Presentation Draft (v1.2.0 Build 22.1)

> **Status:** Draft only. Publish nothing until Daz approves each step after ISO boot testing, `revenant-verify check` clean, and offline `minisign` signing.

---

## 1. Repository Presentation (GitHub "About" Sidebar)

- **About Description**:
  `Sovereign, local-first agentic Linux OS for Panasonic Toughbook CF-52 (v1.2.0 Build 22.1): offline Qwen LLM, voice, Bugalugs Online (Muse), optional role packs, electronics bench suite, and verified OTA.`
- **Website Link**: `https://sourceforge.net/projects/revenant-os/`
- **Topics**: Keep existing topics and add `electronics`, `sdr`, `accessibility`, `privacy`, `field-computing`, `debian-linux`.
- **Social Preview Image**: Use `revenant_logo.png` or `revenant_bootsplash.png` (clean Revenant branding, readable at thumbnail size, zero personal data).
- **Licence Sidebar**: Confirm GitHub shows **MIT License** after `beta` merges to `main`, matching `LICENSE`, `README.md`, and SourceForge (upstream OS packages remain under their respective licences).

---

## 2. GitHub Release Draft (`v1.2.0-build22.1`)

- **Tag / Target**: `v1.2.0-build22.1` on `main` (only after `beta` -> `main` merge is approved).
- **Skipped Build Notice (`v1.1-build21.2`)**: If a `v1.1-build21.2` tag or release exists on GitHub, mark it clearly as **Skipped / Superseded by v1.2.0 (Build 22.1)** without deleting anything unless approved.
- **Release Notes**: Pull user-facing notes, upgrade instructions (`sudo revenant-update`), rollback (`sudo revenant-update --rollback`), and known issues from `CHANGELOG.md`.
- **Assets to Attach**:
  - `revenant_os_1.2_build22.1.iso.001` & `.002` (verified by reassembly SHA-256)
  - `SHA256SUMS.txt` & `SHA256SUMS.txt.minisig`
  - `OTA-SHA256SUMS` & `OTA-SHA256SUMS.minisig`
  - `keys/revenant-release.pub`
  - `SBOM.md`, `sbom-spdx.json`, `LICENCE-SUMMARY.md`

---

## 3. Pre-Publish Checklist

| Item | State | Notes |
| :--- | :--- | :--- |
| Community files (`SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, `.github/ISSUE_TEMPLATE/`) | Done (local) | Ready for `beta` commit |
| `README.md` synced with `wiki/Home.md`, `CHANGELOG.md`, and `docs/20-RELEASE-PLAN.md` | Done (local) | Exact ISO size updated once build finishes |
| 21-page operating manual (`wiki/*.md`) + 3 audit/publish reports | Drafted (local) | Unpublished until Daz approves |
| `revenant_os_1.2_build22.1.iso`, split `.001`/`.002`, `SHA256SUMS.txt` | Done (final) | `3,713,845,248` bytes (`659f197c0d7f1c2d4e0bbccce9073db1682531ffdfe08960798b965f21725b37`); `.001` (`13eb7204...`) + `.002` (`06042987...`) + `SHA256SUMS.txt` verified |
| Offline `minisign` keypair & `.minisig` signatures | Done (signed) | Public key `RWT3xUijARr0+hTnVZLHmZtvEYyZgBtM2Wo0Z+/slml4Iqs4F0kC5CLd` in `keys/revenant-release.pub`; private key strictly outside repo at `D:\fixit\Documents\revenant-release.key` |
| ISO boot test, `beta` -> `main` merge, tag, GitHub Release, SourceForge FRS upload | Complete | Promoted to `main` as `v1.2.0-build22.1`; GitHub Release and SourceForge `v1.2-Build22.1/` both uploaded |
