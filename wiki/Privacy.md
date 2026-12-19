# Privacy and Licensing

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## Local Mode Sends Nothing

When you use **Revenant Local Agent (Offline)** (`llama-server`, Qwen2.5-Coder, `whisper.cpp`, Piper TTS, OpenViking memory, `revenant-bench`, or `revenant-field` calculators), **zero data leaves your Toughbook**.

## What Leaves This Machine When You Use Online Features

| Feature | What It Sends | Where It Goes | How to Turn It Off |
| :--- | :--- | :--- | :--- |
| **Bugalugs Online** | Your Muse session and chat messages | `https://muse.ai` | Do not open `Super+B`; use `/local` |
| **OmniRoute `/cloud`** | Prompt text to your chosen cloud provider | Configured provider API | Run `/local` in `revenant-agent` |
| **OTA Updates** | HTTPS requests for `version.json`, `OTA-SHA256SUMS`, scripts | `github.com` / `raw.githubusercontent.com` | Do not run `revenant-update` |
| **Pack Downloads** | `apt-get` package requests | Debian APT mirrors | Do not run `revenant-packs install` |
| **Model Downloads** | GGUF model download requests | `huggingface.co` | Keep existing local model |
| **Tailscale Bridge** | Encrypted WireGuard tailnet traffic | Your private tailnet only | Off by default; `bugalugs-bridge down` |
| **Ham / Mechanic Lookups** | Callsign/solar or VIN/MOT queries | `hamqth.com`, NOAA, DVSA, NHTSA | Do not run `/call`, `/solar`, `/mot`, `/vin` |
| **Offline Map Downloads** | Regional `.osm.pbf` download requests | `download.geofabrik.de` | Do not run `revenant-field maps download` |

## License

Revenant OS original configuration files, build scripts, custom tools, pack manifests, and documentation are released under the **MIT License (`Copyright (c) 2026 fixitdaztv`)**. Upstream Linux kernel, Debian packages, firmware, and third-party apps remain under their own respective licences (GPL, LGPL, Apache, BSD, MPL, and vendor licences).
