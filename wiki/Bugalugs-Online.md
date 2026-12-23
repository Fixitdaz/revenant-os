# Bugalugs Online (Muse)

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

Bugalugs Online connects you to Meta Muse at `https://muse.ai` in a dedicated desktop window while keeping your local Toughbook Qwen agent strictly offline and separate.

## Launching Bugalugs Online

- Press **`Super+B`** in XFCE or i3 (`Super+M` stays bound to the local offline voice coordinator).
- Click **Bugalugs Online (Muse)** in your Applications menu or desktop.
- Run `bugalugs` in a terminal, or `/bugalugs` inside `revenant-agent`.

## First-Run Login & Isolated Profile

Each user signs in with their **own** Muse account at `https://muse.ai`. Your session is stored in an isolated browser profile (`~/.local/share/revenant/bugalugs-browser`) using Vivaldi app mode (`--app=https://muse.ai --class=BugalugsOnline`) so it stays separate from normal browsing. No credentials, cookies, or tokens are shipped in the Revenant ISO.

## Honest Offline Fallback

When you have no internet connection (or run `bugalugs --offline`):
- Bugalugs Online reports plainly that `muse.ai` is unreachable.
- It offers **Revenant Local Agent (Offline)**, which runs local Qwen on your Toughbook. Local Qwen is never disguised as Bugalugs in the cloud.

## Manual Handoff Folders

Use `~/Bugalugs-Outbox` and `~/Bugalugs-Inbox` (or `/bugalugs outbox`) to stage logs, photos, or documents you want to attach manually in Muse. Nothing is uploaded automatically.

## Optional Tailscale Reverse Bridge (Off by Default)

If you want your Muse agent to reach approved Toughbook services such as key-only SSH over a private tailnet:
- Tailscale is pre-installed in Revenant OS with `tailscaled` **disabled by default** (no auto-join, no Funnel, no exit node, and no subnet routes).
- Opt in explicitly with `bugalugs-bridge setup` (or `sudo systemctl enable --now tailscaled && sudo tailscale up`).
- Verify your tailnet IP with `tailscale ip -4` or `bugalugs-bridge status`.
- Leave cleanly with `bugalugs-bridge down` (or `sudo tailscale down && sudo systemctl disable --now tailscaled`). Tailscale Funnel is never enabled.
