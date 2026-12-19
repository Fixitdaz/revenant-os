# Bugalugs Online (Muse) **[Beta Channel]**

> **Channel Notice:** Bugalugs Online is currently in the **Beta Channel** (`sudo revenant-update --beta`) and ships in the upcoming new-year release.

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
- Tailscale is not installed in the base ISO and never auto-joins on boot.
- Run `bugalugs-bridge setup` to inspect download size (~45 MB), confirm installation, and run `tailscale up`.
- Check or stop it with `bugalugs-bridge status` and `bugalugs-bridge down`. Tailscale Funnel is never enabled.
