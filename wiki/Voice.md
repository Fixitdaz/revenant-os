# Voice (`revenant-voice` and `Super+M`)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## What It Does

Revenant Voice runs 100% offline speech-to-text (`whisper.cpp` with `ggml-tiny.en.bin`) and neural text-to-speech (`piper` with `en_US-lessac-medium.onnx`).

## How to Open It

- Press **`Super+M`** (or `Alt+Ctrl+M` in i3) to open the local voice coordinator.
- Click **Revenant Voice Assistant** on your desktop, or run `revenant-voice` in a terminal.
- Inside `revenant-agent`, use `/voice on|off`, `/handsfree on|off`, `/mic`, `/listen`, `/talk`, `/mute`, and `/unmute`.

## Worked Example

```bash
revenant-voice
```

Or inside `revenant-agent`:

```text
> /voice on
> /handsfree on
```

## Files & Folders

- Whisper binary & model: `/opt/whisper/whisper-cli`, `/opt/whisper/models/ggml-tiny.en.bin`
- Piper binary & voice model: `/opt/piper/piper`, `/opt/piper/models/en_US-lessac-medium.onnx`

## Troubleshooting & Turning Off

- If microphone capture fails, test with `arecord -l` and `arecord -d 3 /tmp/test.wav && aplay /tmp/test.wav`, or open `pavucontrol`.
- Turn off voice talkback anytime with `/voice off` or `/mute`, and stop hands-free mode with `/handsfree off`.
