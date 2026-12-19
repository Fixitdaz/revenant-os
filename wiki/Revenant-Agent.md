# Revenant Agent (`revenant-agent`)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## What It Does

`revenant-agent` is your terminal AI field commander backed by local `llama-server` (`127.0.0.1:8080/v1`) and OpenViking memory, with optional OmniRoute cloud routing and deterministic tool integrations.

## How to Open It

- Click **Revenant Local Agent (Offline)** on your desktop or XFCE menu.
- Run `revenant-agent`, `ai`, `ai-mechanic`, `ai-electronics`, `ai-sysadmin`, or `ham` in a terminal.
- In i3, press `Super+Shift+A` (general), `Super+Shift+E` (electronics), `Super+Shift+M` (mechanic), or `Super+Shift+S` (sysadmin).

## Commands, Personas & Guardrails

- **Personas**: `/general`, `/mechanic`, `/electronics`, `/sysadmin`, `/ham`, plus any installed pack persona.
- **Engine switching**: `/local` uses offline Qwen and stops OmniRoute; `/cloud start|free|models|model <id>` uses OmniRoute free-tier or configured cloud providers.
- **Guardrails & `/kamikaze`**: Shell tool calls require confirmation by default. Destructive commands always require typing `YES` explicitly. `/kamikaze on` (autonomous step chaining) is opt-in and `/kamikaze off` turns it back off.
- **Memory & sessions**: `/compact` summarizes context; `/save <name>`, `/load <name>`, `/sessions` manage conversation history; `@/path/to/file` attaches a local file into your prompt; `/skills` and `/skill <name>` load offline skill guides; `Tab` completes slash commands.

```text
> /mechanic
[✓] Switched to Motor Mechanic Field Diagnostic Agent
> /local
[✓] Offline Local Engine active. OmniRoute stopped.
```

## Files & Folders

- Agent config: `~/.config/revenant/agent.json`
- Saved sessions: `~/.local/share/revenant/sessions/`
- Skill packs: `/usr/share/revenant/skills/*/SKILL.md`

## Troubleshooting & Turning Off

- Type `/quit` or press `Ctrl+Q` to exit.
- If `llama-server` is busy or stopped, check `revenant-services status`.
