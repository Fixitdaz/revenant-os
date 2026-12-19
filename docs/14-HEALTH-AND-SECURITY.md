# Hardware Health, Security, Model Manager & Bugalugs Handoff

Phase 3A adds four practical system tools to Revenant OS: a ten-second hardware health dashboard, a security and privacy dashboard, a RAM-aware local model manager, and manual Bugalugs handoff folders.

---

## 1. Hardware Health Dashboard (`revenant-health`)

Run `revenant-health` from the Applications menu, run `revenant-health --cli` in a terminal, or type `/hw` or `/health` inside `revenant-agent`.

- **Battery**: charge percentage, health percentage, cycle count, charge/discharge rate, estimated remaining time, and AC state.
- **Disk**: root free space and SMART status, temperature, power-on hours, and reallocated/pending sectors when `smartmontools` is installed and readable.
- **CPU & RAM**: CPU model, core count, thermal zone temperature, load average, RAM/swap usage, and top 5 memory processes.
- **Network**: interfaces, IP addresses, Wi-Fi signal/channel, default route, DNS, and online/offline check.
- **USB, Serial & SDR**: connected USB devices, serial ports, and SDR detection (`RTL-SDR`, `HackRF`, `Airspy`, `SDRplay`).
- **Services & OTA**: `llama-server`, `openviking`, `ssh`, `ufw`, OTA channel, build version, and snapshot status.
- **Honest states**: If SMART data or battery telemetry is unavailable, `revenant-health` says so plainly instead of inventing a percentage score.
- **Sanitised export**:
  ```bash
  revenant-health --export ~/health.md        # Strips username, home path, and IP addresses
  revenant-health --export ~/raw.md --include-private
  ```

---

## 2. Security & Privacy Dashboard (`revenant-security`)

Run `revenant-security` from the Applications menu, run `revenant-security --cli`, or type `/security` inside `revenant-agent`.

- **Firewall, Ports & SSH**: Checks UFW status, listening sockets (`ss`), and whether SSH password login or root login is enabled.
- **Disk Encryption**: Checks whether the root filesystem uses LUKS/dm-crypt and warns honestly when you are running an unencrypted live USB session.
- **Password Managers**:
  - **Bitwarden** is pre-installed in the base ISO.
  - **KeePassXC** (`0.04 MB` DL / `0.08 MB` + Qt deps via the optional `security` pack, `~18 MB` DL / `~45 MB` disk) lets you keep a 100% offline local `.kdbx` vault:
    ```bash
    sudo revenant-packs install security
    keepassxc
    ```
- **What Leaves This Machine**: Run `revenant-security leaves` (or `/security leaves`) to inspect every online feature, what it sends, where it goes, and how to turn it off. Local mode (`Revenant Local Agent (Offline)`, Whisper, Piper, OpenViking) sends nothing.
- **Secure File Wipe**: Run `revenant-security wipe <file>`. It explains SSD/flash wear-leveling limits and requires you to type the exact filename before wiping.

---

## 3. Local Model Manager (`revenant-models`)

Run `revenant-models` in a terminal or `/models` inside `revenant-agent`:

```bash
revenant-models list                 # Installed models, sizes, RAM, context, tok/s
revenant-models benchmark            # Run fixed prompt against llama-server and save tok/s
revenant-models use 1.5b             # Syncs /etc/revenant/model_preference + wizard state
revenant-models download 3b          # Shows size, confirms, resumes, verifies SHA-256
revenant-models delete <filename>    # Warns if only model; requires exact filename
```

- Follows the Phase 1 RAM rules: under **6 GB RAM** keeps `Qwen2.5-Coder-1.5B`; **6 GB and over** may run `Qwen2.5-Coder-3B`.
- `llama-server.service` reads `/etc/revenant/model_preference` so the wizard, OTA gating, and `revenant-models` stay in sync.

---

## 4. Bugalugs Handoff Folders (`~/Bugalugs-Outbox` & `~/Bugalugs-Inbox`)

- Created automatically on first run and during `sudo revenant-update` with desktop shortcuts and a `README.txt` in each folder.
- **Outbox**: Drop logs, photos, or documents into `~/Bugalugs-Outbox`, press `Super+B` to open Bugalugs Online (Muse), and attach them in chat. Files are **never** sent automatically.
- **Inbox**: Save files Bugalugs gives you into `~/Bugalugs-Inbox`.
- Inside `revenant-agent`, run `/bugalugs outbox` to list files in `~/Bugalugs-Outbox` and open the folder.
