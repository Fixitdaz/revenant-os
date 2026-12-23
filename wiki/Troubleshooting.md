# Troubleshooting

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

- **No browser found for Bugalugs Online (`Super+B`)**: Revenant OS looks for `vivaldi-stable`, `vivaldi`, `chromium`, `chromium-browser`, or `google-chrome` for isolated app mode, then falls back to `firefox`. Install Vivaldi or Chromium if missing.
- **Captive portal or Muse login loop**: Open `https://muse.ai` once or visit a plain HTTP test page in regular Vivaldi to accept Wi-Fi captive portal terms. To clear a stuck Bugalugs browser session cleanly, remove `~/.local/share/revenant/bugalugs-browser`.
- **Offline detection false positive**: Run `bugalugs --status` (or `/bugalugs status`) to inspect DNS/HTTPS reachability to `muse.ai`. Use `bugalugs --local` to launch the local offline agent immediately.
- **Serial port permission denied (`/dev/ttyUSB0`, `/dev/ttyACM0`)**: Never `chmod 666` a device node. Add your user to the `dialout` group (`sudo usermod -aG dialout "$USER"`), then log out and back in. Run `/serial list` to inspect permissions and chipsets.
- **Model too large for Toughbook RAM**: Machines under 6 GB RAM should run `Qwen2.5-Coder-1.5B`. Use `revenant-models list` and `revenant-models use 1.5b` (or `/models`) if a larger model causes heavy swap thrashing.
- **Pack install failure or checksum mismatch**: If `revenant-packs` or `revenant-update` refuses a file due to a SHA-256 mismatch, do not force-overwrite it manually. Check your network/proxy, run `sudo apt-get update` for APT packs, or retry `sudo revenant-update --beta`.
- **Bluetooth pairing fails on Toughbook CF-52**: The built-in CF-52 Bluetooth adapter (Alps UGTZ4 / CSR) is **Bluetooth 2.1 Classic only** with no BLE support. Scanning works, and BlueZ may log `vcp`/`mcp`/`bap` plugin errors at boot, which is normal for Bluetooth 2.1 hardware. Modern earbuds, phones, and BLE accessories require a USB Bluetooth 5.x dongle.
