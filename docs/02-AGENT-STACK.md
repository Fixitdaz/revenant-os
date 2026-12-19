# Agentic AI Core & Local Inference Architecture

## Overview
Revenant OS is engineered from the ground up to be **Local-First**. It provides a fully functioning, high-performance offline AI agent stack that runs on the Toughbook CF-52's CPU without needing an internet connection, accounts, or subscriptions.

---

## Core Inference Stack

### 1. Embedded `llama-server` (`:8080`)
- **System Service**: Managed automatically by `systemd` (`llama-server.service`).
- **Binary Location**: `/opt/llama.cpp/llama-server`
- **Default Port**: `http://127.0.0.1:8080/v1` (OpenAI-compatible)
- **Active Model**: `Qwen2.5-Coder-1.5B-Instruct` (Q4_K_M GGUF) in `/opt/models/`
- **Attention & KV Cache Architecture**:
  - Configured with a **4,096 token context window** (`--ctx-size 4096`).
  - Uses full-fidelity `f16` Key-Value attention cache (Build 15.3 golden configuration). This completely avoids 4-bit KV quantization errors (`q4_0`), ensuring coherent reasoning, syntax accuracy, and zero repetitive stutter loops.
  - Resource usage: ~1.6 GB total RAM on CPU (fits comfortably inside 4 GB RAM).
- **Service Management**:
  ```bash
  sudo systemctl status llama-server
  sudo systemctl restart llama-server
  ```

### 2. Universal Terminal AI (`ai`)
Revenant OS provides an instant command-line AI assistant accessible from any shell:
```bash
ai "How do I check battery capacity on this Toughbook?"
ai "Write a bash one-liner to parse failed logins in /var/log/auth.log"
ai --mic    # Record voice query via Toughbook microphone and transcribe with local Whisper
```
- Sends the prompt to `http://127.0.0.1:8080/v1/chat/completions`.
- Formats and streams the response directly in the terminal with zero lag.
- Automatically speaks the response aloud using the offline Piper neural TTS engine.

### 3. OpenViking Automated Context Database
- **System Service**: `openviking.service`
- Runs in the background, continuously storing agent interactions, commands, and environment discoveries.
- Provides persistent memory across agent sessions without burning massive context tokens.
- Queryable via CLI:
  ```bash
  ov ls viking://resources/
  ov find "wifi configuration"
  ```

### 4. Autonomous Field Agents

#### Revenant Custom Agent (`revenant-agent`)
Revenant OS features a native, ultra-lightweight autonomous agent written in Python (`/usr/local/bin/revenant-agent`). Engineered for Toughbook dual-core CPUs, **Build 21.0 / 21.1** expands it into a full multi-persona field workstation:

- **Specialized Personas**:
  - `/general` — General Linux & Toughbook computing assistant
  - `/mechanic` — Automotive OBD-II DTC, CAN bus, DVSA MOT, NHTSA & workshop manual specialist
  - `/electronics` — Circuit board diagnostics, multimeter/oscilloscope test points & microcontrollers
  - `/sysadmin` — Linux system recovery, networking, serial comms & disk forensics
  - `/ham` (or `/radio`, or `ham` CLI) — Amateur Radio Field Operator (UK Ofcom / Region 1, `/solar`, `/grid`, `/dist`, `/band`, `/call`, `/qso` ADIF 3.1, `/rig`)

- **Dual-Engine Switching & Online Mode**:
  - `/local` — Runs 100% offline via local `llama-server` (`127.0.0.1:8080`) and cleanly shuts down OmniRoute to reclaim RAM.
  - `/cloud` — Auto-boots the **OmniRoute** multi-provider router (`127.0.0.1:20128`) with out-of-the-box free-tier providers (`/cloud free`, `/cloud models`, `/cloud model <id>`, `/cloud config`).
  - `/bugalugs` & `/bugalugs status` — Launches **Bugalugs Online (Muse)** (`https://muse.ai`) in a dedicated app window when online, or explains the honest fallback to **Revenant Local Agent (Offline)** when offline. See [**09: Bugalugs Online (Muse)**](./09-BUGALUGS-ONLINE.md).

- **Live HUD, Predictive Text & Familiar Shortcuts**:
  - Persistent bottom status bar showing `Engine | Mode | Exec (SAFE[Y/n] / KAMIKAZE) | Voice | Hands-Free | Battery / Temp / RAM`.
  - Fish-style history autosuggestions (`→` to accept) and slash-command tab completion.
  - Standard clipboard shortcuts: `Ctrl+C` (Copy), `Ctrl+V` (Paste), `Ctrl+X` (Cut), `Ctrl+Z` (Undo), `Ctrl+Q` (Exit), and `<Esc>` (Cancel streaming/speech).

- **Autonomous Tool Execution & Safety Guardrails**:
  - `[EXEC: bash_command]` — Executes commands (`Execute? [Y/n/edit]`).
  - `[READ: filepath]` & `[WRITE: filepath | content]` — Reads and writes files (`[Y/n]` confirmation when Kamikaze is OFF).
  - `[FETCH: https://url]` — Fetches web docs or datasheets in Cloud mode.
  - `[DTC: code]` & `[MANUAL: query]` — Offline fault code lookup & private workshop manual search.
  - `/kamikaze [on|off]` — Toggles autonomous multi-step tool execution without per-step prompts.
  - **Hard Safety Guardrails**: Strips hidden ANSI/VT100 escape sequences before displaying prompts and requires typing `YES` in capitals before running catastrophic commands (`rm -rf /`, `mkfs`, `dd of=/dev/sd*`) even in Kamikaze mode.

- **Session, Context & Field Commands**:
  - `/handsfree [on|off]` — Hands-free workshop voice loop (press `Enter` to speak → execute → Piper TTS readout).
  - `/mic` (or `/talk`, `/listen`), `/voice [on|off]` — Manual 5s Whisper STT capture & Piper TTS toggle.
  - `/hw` & `/diag` — Full Toughbook hardware, battery, thermal, network & USB/Serial/OBD-II/CAN sweep (`/diag` sends the sweep straight to the agent).
  - `/compact` — Summarizes older turns to free up the local 4K context window.
  - `/save [name]`, `/load <name>`, `/sessions` — Save and resume troubleshooting sessions across reboots.
  - `@/path/to/file` — Tag any local file inline inside a prompt to attach its contents.
  - `/skills`, `/skill <name>` — List or load offline field skill packs from `/usr/share/revenant/skills/`.
  - `/remember <fact>`, `/recall <query>` — Save and query persistent OpenViking memory.
  - See [**07: Master Mechanic & Diagnostic Suite**](./07-MASTER-MECHANIC-SUITE.md) for `/dtc`, `/vin`, `/recalls`, `/mot`, `/manual`, and `/charm`.
  - See [**08: Amateur Radio / Ham Field Operator Suite**](./08-AMATEUR-RADIO-SUITE.md) for `/ham`, `/solar`, `/grid`, `/dist`, `/band`, `/call`, `/qso`, and `/rig`.

- **How to Launch**:
  ```bash
  revenant-agent          # Interactive text & voice shell
  revenant-agent --mic    # Launch directly with microphone input prompt
  ```
  Or run `ai` with no arguments, or click the **"Revenant Autonomous Agent"** desktop icon.

#### OpenInterpreter Setup
For multi-language code generation and automated script debugging, OpenInterpreter remains available and configured in `/etc/environment` pointing to `http://127.0.0.1:8080/v1`:
```bash
interpreter
```

### 5. Diagnostics & Stack Controller
Launch the integrated control dashboard anytime:
```bash
revenant-services
```
Or double-click the **"Start AI Engine & Services"** icon on your desktop.

### 6. Full-Duplex Offline Voice System (Whisper STT + Piper TTS)
Revenant OS Build 18 introduces a completely offline, two-way conversational voice loop with single-window terminal integration:
- **Speech-to-Text (STT)**: Powered by `whisper.cpp` using the quantized `ggml-tiny.en.bin` model (~75MB) in `/opt/whisper/models/`. Audio is captured via ALSA `arecord` (16kHz 16-bit mono) and transcribed on CPU in under 1.5 seconds.
- **Text-to-Speech (TTS)**: Powered by Piper with `en_US-lessac-medium.onnx` in `/opt/piper/models/`. Generates natural voice output streamed to ALSA `aplay`.
- **Single-Window Coordinator (`<Super>+M` / `revenant-voice`)**:
  - Pressing `<Super>+M` (Windows Key + M) or clicking the desktop voice shortcut coordinates with the running agent process via IPC (`SIGUSR1`).
  - **No Multi-Window Clutter**: If the Revenant Field Agent is already open, pressing `<Super>+M` focuses the existing window and toggles speech listening directly inside it, never spawning extra terminal windows.
  - If the agent is not running, it launches exactly ONE terminal instance with microphone mode active.
- **Interactive Prompt Pre-Filling**:
  - Transcribed speech is typed directly into the active prompt buffer using GNU Readline:
    `revenant ❯ <transcribed text>`
  - The cursor is placed at the end of the line, allowing the user to review the transcription, make manual edits or additions, and hit **Enter** to submit.
- **Panasonic Toughbook CF-52 ALSA Auto-Configuration**:
  - Built-in microphone channels (`Capture`, `Internal Mic`, `Mic Boost`, `Capture Boost`) are automatically unmuted, set to 95%, and enabled with `cap` both on system boot (`/etc/xdg/autostart/revenant-audio.desktop`) and prior to every voice recording.
