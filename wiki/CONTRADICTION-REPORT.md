# Old SourceForge Wiki Contradiction Report

Comparing the 5 existing SourceForge Allura wiki pages (last updated `2026-12-18`: `Home`, `Agent_Stack`, `Amateur_Radio_Suite`, `Master_Mechanic_Suite`, `OTA_Updater`) against the current `v1.2.0` (Build `22.0`) codebase:

1. **ISO Version & Size Badge**: Old `Home` shows `Build 21.2` / `build18.3` download notice and `2.85GB` ISO size badge. Build `21.2` is skipped; `v1.2.0` Build `22.0` supersedes both, and actual SquashFS/ISO sizes are ~3.5 GB.
2. **SSH Default**: Old `Home` and `OTA_Updater` state `22/tcp` SSH is open by default behind UFW. Code in `rebuild_iso.sh` (`v1.2.0`) now keeps `openssh-server` installed but **disabled by default** on new installs, with key-only login and `ufw limit 22/tcp` when enabled. Existing OTA upgrades keep their current SSH state.
3. **Model Wording**: Old `Home` and `Agent_Stack` imply `Qwen2.5-Coder-3B` ships unconditionally. Code in `revenant-update` and `revenant-first-run` ships `1.5B` in the base ISO and gates `3B` behind >= 6 GB RAM + explicit user confirmation.
4. **Legacy `opencode` / `pi-coding-agent` References**: Old `Agent_Stack` / `OTA_Updater` descriptions predate the unified `revenant-agent` + optional pack architecture. `revenant-update` actively removes legacy `opencode` and `@earendil-works/pi-coding-agent`.
5. **Missing v1.2.0 Subsystems**: Old wiki lacks `Bugalugs Online` (`Super+B`), `revenant-packs` (8 packs), `revenant-first-run`, `revenant-bench` (`/bench`), `/health`, `/security`, `/models`, `revenant-field`, `revenant-a11y`, `revenant-backup`, `revenant-bugreport`, checksum-verified OTA (`OTA-SHA256SUMS`), `revenant-verify`, `minisign` verification, and the MIT licence scope clarification.
