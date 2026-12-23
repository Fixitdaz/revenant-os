# Revenant OS Repeatable VM & Live Hardware Test Checklist

No release candidate is ready until every applicable item below is signed off with a date and tester initials. Never skip a check silently; record `PASS`, `FAIL`, or `BLOCKED (reason)` with hardware details.

**Release Candidate Tested:** `__________________`  
**Build / Commit:** `__________________`  
**Tester Initials & Date:** `__________________`

---

## 1. Automated Pre-Flight Checks (WSL / Linux Host)

Run the automated test suite first:

```bash
bash tests/run_all_tests.sh
```

| Check | Status (`PASS`/`FAIL`) | Date & Initials | Notes |
| :--- | :--- | :--- | :--- |
| `bash -n` on `rebuild_iso.sh`, `tools/revenant-update`, `tools/bugalugs*` | | | |
| `python3 -m py_compile` on all `tools/` and `tests/` scripts | | | |
| Embedded `revenant-agent` SHA-256 parity (`rebuild_iso.sh` == `tools/revenant-update`) | | | |
| `sha256sum -c OTA-SHA256SUMS` and `packs/checksums.sha256` | | | |
| `unittest` suites (`test_phase4b`, `test_phase4a`, `test_phase3b`, `test_phase3a`, `test_revenant_bench`) | | | |
| `check_iso_size_budget` within 3.85 GiB SquashFS limit | | | |
| `/etc/os-release` sync: `VERSION_ID`, `VERSION`, and `PRETTY_NAME` match `version.json`, keeping `ID=revenant` and `ID_LIKE=debian` | | | |
| `revenant-sbom` generated `SBOM.md`, `sbom-spdx.json`, `LICENCE-SUMMARY.md` | | | |
| Wiki & Docs Sync Check: `README.md`, `docs/*`, `wiki/*.md`, and `docs/20-RELEASE-PLAN.md` project text agree | | | |

---

## 2. VirtualBox / QEMU VM Functional Checklist

| Check | Expected Result | Status | Date & Initials |
| :--- | :--- | :--- | :--- |
| **ISO Boot (Live)** | Boots cleanly to XFCE and i3 without `out of memory` or kernel panic | | |
| **Install to Disk** | Installer finishes, prompts for your username/password, no `fixitdaz` remnant | | |
| **First-Run Wizard** | Runs once on login, keyboard-only navigation works, skip & resume work | | |
| **Pack Install / Remove (All 8)** | `ham`, `mechanic`, `electronics`, `sysadmin`, `security`, `field`, `accessibility`, `rescue` show sizes, verify checksums, install & remove cleanly | | |
| **OTA Update (Beta & Stable)** | `sudo revenant-update --beta` and `--stable` verify `OTA-SHA256SUMS`, write `/var/lib/revenant/last-verified-update.json` | | |
| **OTA Rollback** | `sudo revenant-update --rollback` restores previous binaries, docs, and pack state | | |
| **Offline Mode (NIC disabled)** | `revenant-agent` runs local Qwen; `bugalugs --offline` shows honest fallback | | |
| **Bugalugs Online (`Super+B`)** | Opens `https://muse.ai` in Vivaldi app profile; login persists on reopen | | |
| **Local Voice (`Super+M`)** | Triggers local Whisper STT + Piper TTS coordinator without conflict | | |
| **Bench Mode (`/bench`)** | Prompt changes to `bench>`; bare `cap 102`, `resistor`, `part NE555`, `smdmark A7` work; `Ctrl+C` exits bench mode only | | |
| **Health & Security (`/hw`, `/security`)** | Displays battery/SMART/network/firewall/ports; SSH is `DISABLED` on fresh install; `ssh enable` sets key-only + UFW limit | | |
| **Tailscale & `/etc/os-release`** | `tailscale version` works, `tailscaled` disabled by default, `/var/lib/tailscale` is `0700` root-owned; `/etc/os-release` matches `version.json` (`ID=revenant`, `ID_LIKE=debian`) | | |
| **`fail2ban` & `systemd` units** | `fail2ban` active on fresh install with `/etc/fail2ban/jail.local` (`backend = systemd`), `fail2ban-client status sshd` healthy, `systemctl --failed` shows 0 failed units | | |
| **UFW SSH rate limit** | When SSH is enabled, `sudo ufw status` shows `LIMIT` on `22/tcp` (v4 and v6), never plain `ALLOW` | | |
| **Accessibility (`revenant-a11y`)** | Large text, high contrast, OpenDyslexic, Orca, and `off all` restore cleanly | | |
| **USB Backup & Bug Report** | `revenant-backup usb` writes `SHA256SUMS.txt` + `RESTORE-INSTRUCTIONS.txt`; `revenant-bugreport` strips usernames/IPs/tokens before save | | |
| **XFCE & i3 Sessions** | Both sessions launch, shortcuts (`Super+B`, `Super+M`) work without duplicate bindings | | |

---

## 3. Live Toughbook CF-52 Hardware Checklist

| Check | Expected Result | Status | Date & Initials |
| :--- | :--- | :--- | :--- |
| **BIOS / Legacy & UEFI Boot** | Boots from flashed USB stick on CF-52 | | |
| **Wi-Fi, Bluetooth & Audio** | `iwlwifi` connects, `arecord` mic capture and speaker output work | | |
| **Battery & Brightness Keys** | ACPI battery readout matches `/health`; `brightnessctl` / torch SOS restores backlight | | |
| **Serial / USB / SDR / GPS** | `/serial list` detects FTDI/CH340/CP210x; `gpspipe` live fix or honest unavailable | | |
