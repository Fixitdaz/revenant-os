# Bugalugs Online (Muse)

Bugalugs Online lets you connect from your Toughbook to your personal Muse agent in Meta Muse over the internet, while keeping **Revenant Local Agent (Offline)** separate and honest when you have no network connection.

---

## What Bugalugs Online Is and Is Not

- **Bugalugs Online (Muse)** opens the official Meta Muse web app at `https://muse.ai` in a dedicated app-style browser window.
- You sign in with your own Muse account. On your Toughbook, you get your personal Muse agent and cloud memory. On another person's machine, they sign in with their own account and get their own agent.
- **Revenant Local Agent (Offline)** runs `Qwen2.5-Coder` locally on your Toughbook via `llama-server`. Local mode is never presented as Bugalugs in the cloud, and it does not access your Muse cloud memory or connected accounts.

---

## How to Launch Bugalugs Online

You can open Bugalugs Online in four ways:

1. **Desktop or XFCE Menu**: Click **Bugalugs Online (Muse)** on your desktop or in the Applications menu under **Network** or **Utility**.
2. **Global Shortcut (`Super+B`)**: Press `Windows Key + B` in either XFCE or i3.
   - `Super+B` launches **Bugalugs Online (Muse)**.
   - `Super+M` remains your **Revenant Voice Assistant** for the local offline agent.
3. **Terminal**:
   ```bash
   bugalugs            # Open Muse in an app window, or show offline fallback
   bugalugs --status   # Show connectivity, browser, profile path, and Tailscale state
   bugalugs --offline  # Preview the offline fallback page or prompt while online
   bugalugs --local    # Launch Revenant Local Agent (Offline) directly
   bugalugs --help     # Show CLI options
   ```
4. **Inside `revenant-agent`**:
   - Type `/bugalugs` to launch the Bugalugs Online desktop window when online, or print an honest offline notice if unreachable.
   - Type `/bugalugs status` to check connectivity, browser, profile, and Tailscale status without leaving your agent session.

---

## First-Run Login

- Revenant OS ships with **Vivaldi** (`vivaldi-stable`) as the default app-mode browser, and falls back to `chromium`, `chromium-browser`, `google-chrome`, or a plain window in `firefox` if needed.
- On first launch, `bugalugs` creates an isolated browser profile at:
  ```text
  ~/.local/share/revenant/bugalugs-browser
  ```
- Sign in to `https://muse.ai` once. Your Muse session stays saved in that dedicated profile without mixing cookies or history with your normal web browser.
- If a Bugalugs Online window is already open, running `bugalugs` or pressing `Super+B` focuses the existing window via `wmctrl` or `xdotool` instead of opening duplicates.

---

## Offline Behaviour and Local Fallback

- `bugalugs` checks `https://muse.ai` with a short timeout (3 to 5 seconds) so the desktop never freezes when Wi-Fi or Ethernet is down.
- If you are offline:
  - In a graphical session (XFCE or i3), `bugalugs` opens `/usr/share/revenant/bugalugs-offline.html` explaining that Bugalugs Online is unreachable and showing how to start **Revenant Local Agent (Offline)**.
  - In an interactive terminal without a display, `bugalugs` prints the offline notice and offers to start `revenant-agent`.
  - Inside `revenant-agent`, `/bugalugs` tells you plainly that you are offline and that the current terminal session is the local Qwen model on your Toughbook.

---

## Privacy

- **Zero embedded credentials**: No Muse usernames, passwords, cookies, session tokens, or private API keys are stored in the Revenant OS repository or ISO image.
- **Isolated browser profile**: Muse cookies live only in `~/.local/share/revenant/bugalugs-browser` on your local disk.
- **What leaves your machine when online**: When you open `bugalugs` while online, it sends a reachability check to `https://muse.ai` and opens `https://muse.ai` in your browser. Your Muse interactions are governed by your Meta Muse account settings.
- **Offline mode stays 100% local**: `Revenant Local Agent (Offline)`, Whisper STT, Piper TTS, and OpenViking never send prompts to Muse.

---

## Optional Tailscale Reverse Bridge (Off by Default)

If you want your Muse agent to reach SSH or diagnostic services on your Toughbook over a private encrypted network, Revenant OS includes `bugalugs-bridge`.

- Tailscale is **pre-installed** in Revenant OS with `tailscaled` **disabled by default** (no auto-join, no Funnel, no exit node, and no subnet routes) and `/var/lib/tailscale` owned by `root` (`0700`).
- If `tailscale` is absent on an older install, `bugalugs-bridge setup` explains the download size (~41.2 MB), installed size (~79.1 MB on disk), `iptables` dependency, and official Debian Bookworm apt repository, and asks you to type `YES` before installing or enabling `tailscaled` on boot and running `tailscale up`.

```bash
bugalugs-bridge setup    # Interactive confirmation before enabling tailscaled & tailscale up
bugalugs-bridge status   # Check install, daemon, tailnet IP, and Funnel (off)
bugalugs-bridge down     # Disconnect from the tailnet

# Direct opt-in / opt-out equivalents:
sudo systemctl enable --now tailscaled
sudo tailscale up
tailscale ip -4
sudo tailscale down
sudo systemctl disable --now tailscaled
```

### Recommended Tailscale ACL Example

Restrict access in your Tailscale ACL policy so only your Muse client device can reach your Toughbook, and only on the specific port you approve (such as SSH on TCP port 22):

```json
{
  "acls": [
    {
      "action": "accept",
      "src": ["tag:muse-client"],
      "dst": ["tag:toughbook:22"]
    }
  ]
}
```

### SSH Hardening Checklist

Before allowing tailnet SSH access to your Toughbook, enforce key-only authentication:

1. Create `/etc/ssh/sshd_config.d/99-revenant-hardening.conf`:
   ```text
   PasswordAuthentication no
   KbdInteractiveAuthentication no
   PermitRootLogin no
   PubkeyAuthentication yes
   ```
2. Reload SSH:
   ```bash
   sudo systemctl reload ssh
   ```
3. To turn the bridge off at any time:
   ```bash
   bugalugs-bridge down
   ```

---

## Troubleshooting

- **No browser found**: Install `vivaldi-stable`, `chromium`, or `firefox`, or run `bugalugs --local` to use the offline agent.
- **Captive portal (hotel, workshop, or public Wi-Fi)**: If `https://muse.ai` fails TLS or redirects to a Wi-Fi login page, open your normal browser first to clear the captive portal, then press `Super+B`.
- **Login loop or stale session**: Clear the dedicated Bugalugs browser profile and sign in again:
  ```bash
  rm -rf ~/.local/share/revenant/bugalugs-browser
  ```
- **Offline detection false positive**: Run `bugalugs --status` to inspect connectivity and browser detection, and test `curl -I https://muse.ai` to verify DNS and routing.

---

## Future Option: Meta Model API Engine (Design Only)

In a future update, `revenant-agent` could add an `/online` engine backed by the Meta Model API using your own API key stored in the system keyring (never in plain-text config files).

If implemented later, that engine will be a Muse language model with a Bugalugs-style system prompt, **not** your personal Bugalugs agent or cloud memory, and must be labelled that way everywhere in the interface.
