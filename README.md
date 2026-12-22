# 💀 REVENANT OS (Agentic Core Edition)

<div align="center">

<a href="https://sourceforge.net/projects/revenant-os/">
  <img src="./docs/assets/sourceforge_rising_star_dark.png" alt="SourceForge Rising Star Award" width="140" />
</a>

### 🏆 Winner of the SourceForge Rising Star Award 🏆
*Recognized among 500,000+ open-source projects for milestone downloads and community engagement!*

</div>

> **Sovereign, Local-First Agentic AI Linux Operating System for Panasonic Toughbooks & Field Laptops**

[![SourceForge Rising Star](https://img.shields.io/badge/SourceForge-Rising_Star_Award_Winner-gold?style=for-the-badge&logo=sourceforge)](https://sourceforge.net/projects/revenant-os/)
[![Build Status](https://img.shields.io/badge/build-1.2_Build_22.0-00f0ff?style=for-the-badge&logo=linux)](https://github.com/Fixitdaz/revenant-os/releases)
[![Download ISO](https://img.shields.io/badge/SourceForge-Download_Full_ISO_(3.46_GiB)-orange?style=for-the-badge&logo=sourceforge)](https://sourceforge.net/projects/revenant-os/files/latest/download)
[![Target](https://img.shields.io/badge/Hardware-Panasonic_Toughbook_CF--52-ff007f?style=for-the-badge&logo=panasonic)](https://github.com/Fixitdaz/revenant-os)
[![Base](https://img.shields.io/badge/Kernel-Linux_6.1_Debian_Bookworm-purple?style=for-the-badge&logo=debian)](https://github.com/Fixitdaz/revenant-os)
[![Local Engine](https://img.shields.io/badge/Local_LLM-Qwen2.5--Coder--1.5B_(3B_Optional)-brightgreen?style=for-the-badge)](https://github.com/Fixitdaz/revenant-os)
[![Voice I/O](https://img.shields.io/badge/Voice-Whisper_STT_+_Piper_TTS-yellow?style=for-the-badge)](https://github.com/Fixitdaz/revenant-os)
[![Release Channels](https://img.shields.io/badge/Channels-Stable_&_Beta-blue?style=for-the-badge)](https://github.com/Fixitdaz/revenant-os)

> [!IMPORTANT]
> **Revenant OS 1.2.0 (Build 22.0 Stable) - Bugalugs Online, Optional Packs, Electronics Bench & Verified OTA**  
> **Build 21.2 is skipped.** Download the full single-file ISO from [SourceForge](https://sourceforge.net/projects/revenant-os/files/latest/download) or the split volumes (`.001` + `.002`) from [GitHub Releases](https://github.com/Fixitdaz/revenant-os/releases/tag/v1.2.0-build22.0). Existing ISO installs upgrade via `sudo revenant-update`:
> - **Multi-Persona Field Agent (`revenant-agent`)**: Switch between `/general`, `/mechanic`, `/electronics`, `/sysadmin`, and `/ham` (`ham` CLI), powered by local offline `Qwen2.5-Coder` (`/local`, `1.5B` in base ISO; `3B` optional with >= 6 GB RAM and your confirmation) or optional on-demand `OmniRoute` cloud routing (`/cloud`, off until chosen). Local mode sends nothing over the network; see [Privacy](./wiki/Privacy.md).
> - **Safety Guardrails (`/kamikaze`)**: Commands require confirmation by default, and destructive commands require typed `YES`. Autonomous `/kamikaze` chaining is opt-in (`/kamikaze on` / `off`).
> - **New Commands**:
>   - `revenant-verify check`: verify installed Revenant OS files against `OTA-SHA256SUMS` and detached `minisign` signatures (verified with `/etc/revenant/minisign.pub`)
>   - `revenant-sbom`: generate the Software Bill of Materials (`SBOM.md`, `sbom-spdx.json`, `LICENCE-SUMMARY.md`)
>   - `revenant-build-record`: record build inputs, package/model checksums, and reproducibility info
>   - `/bench`: enter deterministic Electronics Bench Mode inside `revenant-agent`
>   - `/health`: view the 10-second Toughbook hardware & SMART health dashboard
>   - `/security`: inspect UFW, listening ports, SSH state (disabled by default on new installs; key-only + UFW rate limit when enabled), what leaves this machine, and confirmed file wipe
>   - `/models`: list, benchmark, select, download, or delete local GGUF models
> - **Full v1.2.0 Suite**: **Bugalugs Online** (`Super+B`), **Optional Role Packs** (`revenant-packs`), **First-Run Setup Wizard** (`revenant-first-run`), **Field & Accessibility Suites** (`/field`, `/a11y`), and **USB Backup & Sanitised Bug Reports** (`/backup`, `/bugreport`). See the [**22-Page Wiki Manual**](./wiki/Home.md) and [**09–20 Docs**](./docs/18-RELEASE-ENGINEERING.md).

---

## ⚡ Overview

**Revenant OS** is an autonomous, mission-hardened Linux distribution engineered specifically for rugged field computing on the **Panasonic Toughbook CF-52** (and compatible x86_64 field hardware). It transforms venerable, indestructible industrial laptops into local-first **Agentic AI workstations**.

Instead of relying on mandatory cloud subscriptions, external API keys, or accounts, Revenant OS embeds a native **offline inference server (`llama-server`)** paired with **Qwen2.5-Coder-1.5B-Instruct**, local **Whisper Speech-to-Text**, and the **OpenViking automated memory context database**. It operates 100% offline in remote environments, while offering seamless Over-The-Air (OTA) upgrades when connected to the internet with dedicated `--stable` and `--beta` channels.

---

## 🛠️ Key Capabilities & Features

### 1. 🧠 Built-In Offline Local Inference (Zero Account / Zero API Setup)
- **Embedded `llama-server` Daemon (`:8080`)**: Managed automatically by `systemd` (`llama-server.service`). Starts on boot and exposes standard OpenAI-compatible endpoints on `http://127.0.0.1:8080/v1`.
- **Pre-Bundled Model**: Loaded with `Qwen2.5-Coder-1.5B-Instruct` (Q4_K_M GGUF). Tuned for CPU execution on Toughbooks (runs fast at 8–14 tokens/sec, requiring only ~1.6 GB RAM).
- **4,096 Token Context Window**: Fast, low-latency 4K context length with pristine `f16` Key-Value attention cache, eliminating CPU cache thrashing and repetition loops.
- **Universal CLI (`ai <prompt>`)**: Simply type `ai "your query"` into any terminal to query the local model instantly, or run `ai --mic` to speak your query. Running `ai` with no arguments launches the interactive Revenant Custom Agent.
- **Full-Duplex Offline Voice (Whisper STT + Piper TTS)**: Spoken voice input transcribed locally via `whisper.cpp` (`tiny.en`), and agent responses spoken aloud through Toughbook speakers via neural Piper TTS.

### 2. 🧬 OpenViking Automated Context Memory
- Runs as an active background service (`openviking.service`) that automatically indexes terminal sessions, commands, notes, and preferences.
- Zero-token memory RAG: Subagents and CLI commands recall prior session contexts without massive token footprints.
- Queryable anytime via `ov ls viking://resources/` or `ov find "query"`.

### 3. 🤖 Autonomous Field Agents Ready Out-of-the-Box
- **Revenant Custom Agent (`revenant-agent`)**: A native, ultra-lightweight autonomous agent written in Python, engineered specifically for Toughbook dual-core CPUs:
  - **Specialized Personas & Dual Engines**: `/general`, `/mechanic`, `/electronics`, `/sysadmin`, `/ham` running on local offline `Qwen2.5-Coder` (`/local`: `1.5B` in base ISO; `3B` optional with >= 6 GB RAM + confirmation) or optional on-demand `OmniRoute` cloud routing (`/cloud`, off until chosen).
  - **Tool Execution & Safety Guardrails**: `[EXEC]`, `[READ]`, `[WRITE]`, `[FETCH]`, `[DTC]`, `[MANUAL]`, `[SOLAR]`, `[GRID]`, `[BAND]`, `[CALL]` require confirmation by default, and destructive commands require typed `YES`. Autonomous `/kamikaze` chaining is opt-in.
  - **Live HUD, Voice & Field Tools**: Persistent bottom telemetry bar, `/handsfree` workshop voice loop, `/mic` Whisper STT, `/voice` Piper TTS, `/hw` & `/diag` hardware/serial sweep, `/compact`, `/save`/`/load`, `@/path/to/file`, and `/skills`.
  - **Master Mechanic Suite**: `/dtc`, `/vin`, `/recalls`, `/mot`, `/manual`, and `/charm` — see [**07: Master Mechanic & Diagnostic Suite**](./docs/07-MASTER-MECHANIC-SUITE.md).
  - **Global Hotkeys**: Press `Super + M` (or `Ctrl + Alt + M`) for the local voice assistant, or `Super + B` for **Bugalugs Online (Muse)**.
  - **Bugalugs Online (Muse)**: Dedicated app-window launcher (`bugalugs` / `/bugalugs`) for your own Meta Muse account at `https://muse.ai`, with honest fallback to `Revenant Local Agent (Offline)` and optional `bugalugs-bridge` Tailscale setup. See [**09: Bugalugs Online (Muse)**](./docs/09-BUGALUGS-ONLINE.md).
  - Launch anytime via `revenant-voice`, `revenant-agent`, `revenant-agent --mic`, `ai`, or the desktop shortcuts.
- **OpenInterpreter**: Pre-configured in `/etc/environment` pointing to `http://127.0.0.1:8080/v1`. Inspects code, executes terminal commands, and edits files autonomously.
- **100% Sovereign Offline Footprint**: Completely self-contained offline architecture with zero external telemetry or cloud proxy dependencies. All inference, memory indexing, and speech recognition run 100% locally on device, saving ~350MB RAM.

### 4. 🖥️ Dual Desktop Environments: XFCE & i3
- **De-Branded LightDM Login**: Completely de-branded login screen featuring the custom `revenant_bootsplash.png` background, Adwaita-dark theme, and the cybernetic Revenant **"R"** logo badge replacing the Debian swirl.
- **Cyber Dark Theme & Obsidian Top Bar**: Full system dark theme (`Adwaita-dark`, `Papirus-Dark`) featuring a solid obsidian black panel (`#0b0f17`) with crisp white/cyan text and icons across the top of the screen.
- **i3 Tiling Window Manager**: Blazing-fast, purely keyboard-driven tiling window manager configured with instant terminal launching (`Mod+Enter`), application menus (`Mod+d`), workspace switching (`Mod+1..9`), and desktop status bars. Read the comprehensive [**i3 Beginner's Manual**](./docs/06-I3-USER-MANUAL.md).
- **Flexible Session Switching**:
  - **At Boot / Login**: The LightDM greeter provides an account selector and a session dropdown (top-right of screen) allowing you to choose between **Xfce Session** and **i3**.
  - **On-the-Fly Switching**: Run `switch-to-i3` or `switch-to-xfce` in any terminal to switch environments instantly without rebooting.

### 5. 🚜 Panasonic Toughbook CF-52 Hardware Hardening & Security
- **Hardened System Firewall (UFW) & SSH Default**: Pre-installed and active by default (`ufw status`), denying all unsolicited incoming connections. On new Build 22.0 installs, `openssh-server` is installed but **disabled by default**; enabling it via the first-run wizard or `sudo revenant-security ssh enable` sets key-only login, disables password/root login, and applies UFW rate limiting on `22/tcp`. Existing installs keep their current SSH state over OTA.
- **Legacy Graphics Acceleration**: Out-of-the-box configuration for Intel GMA 4500MHD / Intel HD graphics via `xserver-xorg-video-intel` and Mesa 3D DRI acceleration.
- **Toughbook Hotkey & Chassis Drivers**: Automatic loading of `panasonic-laptop` kernel driver for hotkeys, brightness controls, battery sensors, and thermal management.
- **Wireless Drivers**: Firmware for Intel PRO/Wireless & Centrino (`firmware-iwlwifi`), Atheros (`firmware-atheros`), Realtek, and Broadcom.
- **Audio Tuning**: Low-latency ALSA + PulseAudio mixer presets for Toughbook internal front stereo speakers and headphone jacks.
- **Power Management**: Pre-tuned `tlp` power saving profiles maximizing battery life in the field.

### 6. 🚀 Native Hard Drive Installer & Clean User Setup
- Graphical one-click installer (`/usr/local/bin/Install_Revenant_OS.sh`) on the live desktop.
- Automatically handles drive partitioning (MSDOS/MBR optimal alignment), ext4 formatting, file replication (`rsync -aAX`), user account creation, sudoers configuration, and native GRUB bootloader installation.
- Clean post-install boot: displays the LightDM login screen prompting for your created username and password (no stuck live `user` autologin).

### 7. 🔄 Over-The-Air (OTA) Dual-Channel Updates
- Keep installed Toughbooks updated over the internet without wiping or reinstalling using the built-in update utility:
  ```bash
  sudo revenant-update
  ```
- **Dual Release Channels**:
  - **Stable Channel** (default): Tracks verified production releases (`main` — Build 22.0):
    ```bash
    sudo revenant-update --stable
    ```
  - **Beta Channel**: Opt-in channel to test cutting-edge features before general release:
    ```bash
    sudo revenant-update --beta
    ```
- Your selected channel is saved in `/etc/revenant/channel` and persists across reboots and updates.
- Check update status anytime or roll back offline to the pre-update snapshot:
  ```bash
  sudo revenant-update --check
  sudo revenant-update --rollback
  ```

---

## 🚀 Installation & Quick Start

1. **Download the ISO**:
   - **Direct Full ISO (Single-Click Download)**:
     [**Download `revenant_os_1.2_build22.0.iso` from SourceForge**](https://sourceforge.net/projects/revenant-os/files/latest/download) *(high-speed global mirror network)*
   - **Alternative Mirror (GitHub Releases Split Volumes)**:
     Download [`revenant_os_1.2_build22.0.iso.001`](https://github.com/Fixitdaz/revenant-os/releases/tag/v1.2.0-build22.0), [`revenant_os_1.2_build22.0.iso.002`](https://github.com/Fixitdaz/revenant-os/releases/tag/v1.2.0-build22.0), `SHA256SUMS.txt`, and `SHA256SUMS.txt.minisig`, then join the split volumes:
     - **Windows (Command Prompt / PowerShell)**:
       ```cmd
       copy /b revenant_os_1.2_build22.0.iso.001 + revenant_os_1.2_build22.0.iso.002 revenant_os_1.2_build22.0.iso
       ```
     - **Linux / macOS**:
       ```bash
       cat revenant_os_1.2_build22.0.iso.001 revenant_os_1.2_build22.0.iso.002 > revenant_os_1.2_build22.0.iso
       ```
   - **Verify Checksum & Signature Before Flashing**:
     ```bash
     sha256sum -c SHA256SUMS.txt
     minisign -Vm SHA256SUMS.txt -P RWT3xUijARr0+hTnVZLHmZtvEYyZgBtM2Wo0Z+/slml4Iqs4F0kC5CLd
     ```
     *(Public key ships at `/etc/revenant/minisign.pub` and [`keys/revenant-release.pub`](./keys/revenant-release.pub). Earlier `build18.3` remains archived as an older release only.)*
2. **Flash to USB**:
   - **Windows**: Use [Rufus](https://rufus.ie/) in *DD Mode* or [BalenaEtcher](https://etcher.balena.io/).
   - **Linux / macOS**:
     ```bash
     sudo dd if=revenant_os_1.2_build22.0.iso of=/dev/sdX bs=4M status=progress conv=fsync
     ```
3. **Boot on Panasonic Toughbook CF-52**:
   - Insert USB into Toughbook USB port.
   - Power on the laptop and tap `F2` to enter the BIOS Setup Utility.
   - Navigate to the **Boot** menu, move your **USB Drive / USB HDD** to the top of the boot order, press `F10` to save and exit.
4. **Install to Internal Storage**:
   - Once on the live desktop, double-click **"Install Revenant OS"**.
   - Enter your username, password, hostname, and select your target drive (e.g. `/dev/sda`).
   - Click **"Yes, Erase & Install"**. Once completed, reboot and remove the USB stick.
5. **Log In & Select Session**:
   - At the login screen, select your username, enter your password, and choose **Xfce Session** or **i3** from the top session dropdown.

---

## 📚 Documentation & Wiki

Explore our dedicated documentation in the [`docs/`](./docs) directory:

- [**01: Getting Started & Boot Guide**](./docs/01-GETTING-STARTED.md) - USB flashing, Toughbook BIOS setup, and live installation.
- [**02: Agentic AI Core & Local LLM Manual**](./docs/02-AGENT-STACK.md) - llama-server, Qwen2.5 local model (4K context), OpenViking memory daemon, and agent orchestration.
- [**03: Dual Desktop Environments**](./docs/03-DESKTOP-ENVIRONMENTS.md) - Using XFCE, mastering the i3 window manager, and switching sessions.
- [**04: Toughbook Hardware Optimization**](./docs/04-HARDWARE-OPTIMIZATION.md) - Hotkeys, battery tuning, and display drivers.
- [**05: Over-The-Air (OTA) Updates**](./docs/05-OTA-UPDATER.md) - Updating installed systems over the air.
- [**06: i3 Window Manager Beginner's Manual**](./docs/06-I3-USER-MANUAL.md) - Jargon-free guide, visual splitting diagrams, workflows, and complete keybinding cheat sheet.
- [**07: Master Mechanic & Diagnostic Suite**](./docs/07-MASTER-MECHANIC-SUITE.md) - Offline 28k+ DTC database (`/dtc`), UK DVSA MOT History API (`/mot`), NHTSA VIN/Recalls (`/vin`, `/recalls`), private Haynes/OEM PDF manual indexer (`/manual`), Operation CHARM connector (`/charm`), and offline field skills.
- [**08: Amateur Radio / Ham Field Operator Suite**](./docs/08-AMATEUR-RADIO-SUITE.md) - `/ham` persona, `/solar` propagation, `/grid` & `/dist` bearings, `/band` dipole/vertical calculator, `/call` DXCC lookup, `/qso` ADIF 3.1 logger, `/rig` sweep, and Linux Ham stack (`wsjtx`, `fldigi`, `direwolf`, `rtl-sdr`, `hamlib`, `chirp`).
- [**09: Bugalugs Online (Muse)**](./docs/09-BUGALUGS-ONLINE.md) - Dedicated Meta Muse launcher (`Super+B`), `/bugalugs` agent command, honest offline fallback, privacy isolation, and optional Tailscale reverse bridge.
- [**10: Beta Roadmap**](./docs/10-BETA-ROADMAP.md) - Core plus Optional Packs architecture, phase status, and base ISO size audit.
- [**11: Optional Packs (`revenant-packs`)**](./docs/11-PACKS.md) - Install, verify, and remove optional role suites cleanly.
- [**12: First-Run Setup Wizard (`revenant-first-run`)**](./docs/12-FIRST-RUN.md) - Keyboard-only first-login setup, RAM-aware model choice, privacy, and accessibility options.
- [**13: Electronics Bench Suite (`revenant-bench`)**](./docs/13-ELECTRONICS-BENCH.md) - Deterministic calculators, serial/USB tools, curated component & SMD lookup, formulas reference, PDF datasheet indexer, and bench notes.
- [**14: Health, Security, Model Manager & Bugalugs Handoff**](./docs/14-HEALTH-AND-SECURITY.md) - Hardware health dashboard (`/health`), security & privacy (`/security`), local model manager (`/models`), and manual Bugalugs handoff folders (`/bugalugs outbox`).
- [**15: Field & Navigation Tools**](./docs/15-FIELD-TOOLS.md) - Offline OpenStreetMap extracts (`viking`), live GPS (`gpsd`), Maidenhead grid/bearing, torch/SOS, first-aid reference, solar estimator, and field power mode (`/field`).
- [**16: Accessibility & Assistive Suite**](./docs/16-ACCESSIBILITY.md) - Large text, high contrast, Orca screen reader, OpenDyslexic font, sticky/slow keys, and reversible toggles (`/a11y`).
- [**17: Backup, Rescue & Sanitised Bug Reports**](./docs/17-BACKUP-AND-RESCUE.md) - Verified USB backup with restore instructions, read-only rescue inventory, and sanitised bug-report previews (`/backup`, `/bugreport`).
- [**18: Release Engineering, Verification & SBOM**](./docs/18-RELEASE-ENGINEERING.md) - Checksum-verified OTA updates, `sha256sum -c` ISO/pack verification, `/verify`, SBOM, ISO size budget, minisign signing, and SSH defaults.
- [**19: Repeatable VM & Hardware Checklist**](./docs/19-VM-TEST-CHECKLIST.md) - Pre-release verification checklist, automated test runner, and wiki/docs sync check.
- [**20: Release & Upload Plan**](./docs/20-RELEASE-PLAN.md) - SourceForge FRS `rsync` upload plan, mirror verification, and project page notes.
- [**Changelog**](./CHANGELOG.md) and [**Operating Manual Wiki (SourceForge)**](https://sourceforge.net/p/revenant-os/wiki/Home/) - v1.2.0 Build 22.0 release notes and 22 published wiki pages (synced with [`wiki/Home.md`](./wiki/Home.md)).

> **Verify Downloads:** Verify downloaded ISOs with `sha256sum -c SHA256SUMS.txt` and installed Revenant files with `revenant-verify` (`/verify`).

---

## 🛡️ License

Revenant OS original configuration files, build scripts, custom tools, and documentation are released under the **MIT License** (see [LICENSE](./LICENSE) and [NOTICE](./NOTICE)). Third-party Linux kernel components and upstream packages remain governed by their own respective licences (GPL, Apache, BSD, and vendor licences).
