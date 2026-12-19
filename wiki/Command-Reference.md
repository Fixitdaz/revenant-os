# Command Reference (Master Index)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

Every terminal command, `revenant-agent` slash command, and keyboard shortcut present in Revenant OS v1.2.0 (Build 22.0) is indexed below.

---

## 1. Terminal Commands (`/usr/local/bin/`)

| Command | Purpose | Manual Page |
| :--- | :--- | :--- |
| `revenant-agent` (`ai`, `pi`, `pi-agent`) | Interactive multi-persona AI field agent | [Revenant Agent](./Revenant-Agent.md) |
| `ai-mechanic` (`pi-mechanic`) | Launch agent in `/mechanic` persona | [Master Mechanic Suite](./Master-Mechanic-Suite.md) |
| `ai-electronics` (`pi-electronics`) | Launch agent in `/electronics` persona | [Electronics Bench](./Electronics-Bench.md) |
| `ai-sysadmin` (`pi-sysadmin`) | Launch agent in `/sysadmin` persona | [Revenant Agent](./Revenant-Agent.md) |
| `ham` | Launch agent in `/ham` persona | [Amateur Radio Suite](./Amateur-Radio-Suite.md) |
| `revenant-voice` | Offline Whisper STT + Piper TTS voice prompt | [Voice](./Voice.md) |
| `bugalugs` | Open Bugalugs Online (`muse.ai`) or honest offline fallback | [Bugalugs Online](./Bugalugs-Online.md) |
| `bugalugs-bridge` | Optional Tailscale bridge (`setup`, `status`, `down`) | [Bugalugs Online](./Bugalugs-Online.md) |
| `bugalugs-handoff-init` | Create `~/Bugalugs-Outbox` & `~/Bugalugs-Inbox` idempotently | [Bugalugs Online](./Bugalugs-Online.md) |
| `revenant-packs` | Optional pack manager (`list`, `info`, `status`, `install`, `remove`, `is-installed`) | [Packs](./Packs.md) |
| `revenant-first-run` | 9-step setup wizard (`--rerun`, `--terminal`) | [Installation](./Installation.md) |
| `revenant-bench` | Deterministic electronics calculators, part/SMD DB, datasheets, notes | [Electronics Bench](./Electronics-Bench.md) |
| `revenant-health` | 10-second hardware & SMART health dashboard (`--cli`, `--json`, `--export`) | [Health and Security](./Health-and-Security.md) |
| `revenant-security` | Security dashboard, `leaves`, `wipe`, `ssh <status\|enable\|harden\|disable>` | [Health and Security](./Health-and-Security.md) |
| `revenant-models` | Local GGUF manager (`list`, `benchmark`, `use`, `download`, `delete`) | [Models](./Models.md) |
| `revenant-field` | `maps`, `gps`, `grid`, `bearing`, `torch`, `firstaid`, `solar`, `power` | [Field Tools](./Field-Tools.md) |
| `revenant-a11y` | Accessibility helper (`status`, `on`, `off <feature\|all>`) | [Accessibility](./Accessibility.md) |
| `revenant-backup` | Verified USB backup (`usb`), read-only `rescue-info`, `image` | [Backup and Rescue](./Backup-and-Rescue.md) |
| `revenant-bugreport` | Sanitised diagnostic report (`--preview`, `--out`, `--yes`) | [Backup and Rescue](./Backup-and-Rescue.md) |
| `revenant-update` | Checksum-verified OTA updater (`--stable`, `--beta`, `--check`, `--force`, `--rollback`) | [Updates and Rollback](./Updates-and-Rollback.md) |
| `revenant-verify` | Verify installed files (`check`, `generate`, `--pubkey`, `--check-unexpected`) | [Updates and Rollback](./Updates-and-Rollback.md) |
| `revenant-sbom` | Generate `SBOM.md`, `sbom-spdx.json`, and `LICENCE-SUMMARY.md` | [Privacy](./Privacy.md) |
| `revenant-build-record` | Generate `build-record.json` and `BUILD-RECORD.md` | [Updates and Rollback](./Updates-and-Rollback.md) |
| `revenant-services` | Inspect/manage `llama-server` and OpenViking services | [Models](./Models.md) |
| `omniroute-start` / `omniroute-stop` / `omniroute-setup-free` | Manage OmniRoute cloud proxy & free-tier providers | [Revenant Agent](./Revenant-Agent.md) |
| `switch-to-i3` / `switch-to-xfce` | Switch LightDM default desktop session | [Desktop](./Desktop.md) |
| `revenant-i3-help` (`i3-help`) | Display i3 keybinding quick reference | [Desktop](./Desktop.md) |
| `Install_Revenant_OS.sh` | Live USB to internal disk installer | [Installation](./Installation.md) |

---

## 2. `revenant-agent` Slash Commands

- **Personas & Session**: `/general`, `/mechanic` (`/mech`), `/electronics` (`/elec`), `/sysadmin` (`/sys`), `/ham` (`/radio`), `/mode`, `/clear`, `/compact`, `/save`, `/load`, `/sessions`, `/remember`, `/skills`, `/skill <name>`, `/help` (`/?`), `/quit` -> [Revenant Agent](./Revenant-Agent.md)
- **Inference & Cloud**: `/local`, `/cloud`, `/cloud start`, `/cloud stop`, `/cloud free`, `/cloud models`, `/cloud model <id>`, `/cloud config`, `/omniroute`, `/fetch`, `/auto`, `/kamikaze on`, `/kamikaze off`, `/yolo` -> [Revenant Agent](./Revenant-Agent.md)
- **Bugalugs Online**: `/bugalugs`, `/bugalugs status`, `/bugalugs outbox` -> [Bugalugs Online](./Bugalugs-Online.md)
- **Voice**: `/voice on`, `/voice off`, `/handsfree on`, `/handsfree off`, `/mic`, `/listen`, `/talk`, `/mute`, `/unmute` -> [Voice](./Voice.md)
- **Packs & Setup**: `/packs`, `/packs list`, `/packs status`, `/wizard` (`/setup`) -> [Packs](./Packs.md)
- **Electronics Bench**: `/bench`, `/bench status`, `/bench help`, `/ohms`, `/resistor`, `/smd`, `/cap`, `/divider`, `/led`, `/trace`, `/serial`, `/usb`, `/part`, `/chip`, `/component`, `/pinout`, `/smdmark`, `/formulas`, `/datasheet add|search|list`, `/note add|list|search|export` -> [Electronics Bench](./Electronics-Bench.md)
- **Amateur Radio**: `/solar`, `/grid`, `/dist`, `/band`, `/call`, `/qso`, `/qso list`, `/rig` -> [Amateur Radio Suite](./Amateur-Radio-Suite.md)
- **Master Mechanic**: `/dtc`, `/mot`, `/mot setup`, `/vin`, `/recall` (`/recalls`), `/tsb`, `/manual import|search|list|delete`, `/charm`, `/charm config`, `/charm fetch` -> [Master Mechanic Suite](./Master-Mechanic-Suite.md)
- **System, Field & Verification**: `/hw`, `/health`, `/diag`, `/sysinfo`, `/security`, `/security leaves`, `/models`, `/models list`, `/models benchmark`, `/field`, `/a11y`, `/backup`, `/bugreport`, `/verify` -> See respective pages.

---

## 3. Keyboard Shortcuts (XFCE & i3)

| Shortcut | Action | Desktop |
| :--- | :--- | :--- |
| `Super+B` | Open Bugalugs Online (`muse.ai`) or offline fallback | XFCE & i3 |
| `Super+M` / `Alt+Ctrl+M` | Open local offline voice coordinator (`revenant-voice`) | XFCE & i3 |
| `Super+Shift+A` | Open `revenant-agent` terminal | i3 |
| `Super+Shift+E` | Open Electronics specialist agent | i3 |
| `Super+Shift+M` | Open Mechanic specialist agent | i3 |
| `Super+Shift+S` | Open SysAdmin specialist agent | i3 |
| `Super+F1` | Show `revenant-i3-help` cheat sheet | i3 |
| `Mod+Enter` / `Mod+d` | Open terminal / `dmenu` launcher | i3 |
