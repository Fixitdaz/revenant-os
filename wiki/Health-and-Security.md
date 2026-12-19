# Health and Security Dashboards

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## Hardware Health Dashboard (`revenant-health` / `/hw` / `/health`)

Gives a 10-second readout of your Toughbook:
- Battery charge, health, cycle count (when exposed by ACPI), rate, and AC state
- Disk SMART status, temperature, power-on hours, reallocated/pending sectors, and free space (reports unavailable honestly if SMART is absent)
- CPU model/temperature/load, RAM/swap usage, top processes, network interfaces/Wi-Fi signal, USB/serial/SDR devices, and core services
- Export a plain-text or Markdown report (`--export`), sanitised of usernames, home paths, and IP addresses by default

## Security & Privacy Dashboard (`revenant-security` / `/security`)

Displays UFW firewall rules, listening ports, SSH status, OTA update status, disk encryption status (never claims a live USB overlay session is encrypted), KeePassXC (`security` pack) vs. Bitwarden, and local auth failures.

### SSH Default on New Installs

- **New ISO installs**: `openssh-server` is installed but **disabled by default**.
- **Enabling SSH**: Run `sudo revenant-security ssh enable` (or opt in during `revenant-first-run`) to enable key-only login (`PasswordAuthentication no`, `PermitRootLogin no`) and UFW rate limiting (`ufw limit 22/tcp`).
- **Existing installs upgrading over OTA**: Your existing SSH configuration is never changed automatically. If `/security` warns `ENABLED WITH PASSWORD LOGIN`, run `sudo revenant-security ssh harden` after adding your public key to `~/.ssh/authorized_keys`.

### Confirmed File Wipe

`revenant-security wipe <file>` requires typing the exact filename to confirm and warns clearly about SSD/flash wear-leveling limits.

### What Leaves This Machine

Run `revenant-security leaves` (or `/security leaves`) to inspect every online feature, what it sends, and how to turn it off. Local Qwen mode sends nothing over the network.
