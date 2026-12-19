# Local Models (`revenant-models` and `llama-server`)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## What It Does

Manages local GGUF models used by `llama-server` on `http://127.0.0.1:8080/v1` and enforces RAM-aware model sizing.

## RAM Guidance & Download Gating

- **Under 6 GB RAM**: Use `Qwen2.5-Coder-1.5B` (~1.04 GB). `revenant-update` skips `3B` downloads automatically.
- **6 GB RAM or more**: You may choose `Qwen2.5-Coder-3B` (~2.1 GB), downloaded only after confirmation or saved `3b` preference.

## Commands & Worked Examples

```bash
revenant-models list
revenant-models benchmark
revenant-models use 1.5b
sudo revenant-models download 3b
sudo revenant-models delete 3b
```

Inside `revenant-agent`, run `/models`, `/models list`, or `/models benchmark`. `revenant-models delete` warns and refuses to delete your last remaining local model without explicit confirmation.

## Files & Folders

- Models directory: `/opt/models/*.gguf`
- Saved preference: `/etc/revenant/model_preference` (synced with `~/.config/revenant/first-run.json`)
- Systemd unit: `/etc/systemd/system/llama-server.service`
