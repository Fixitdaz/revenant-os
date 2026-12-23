# Installation

[Home](./Home.md) | [Installation](./Installation.md) | [Command Reference](./Command-Reference.md) | [Troubleshooting](./Troubleshooting.md)

## 1. Download & Verify Your ISO

Download `revenant_os_1.2_build22.1.iso` (or the `.001` + `.002` split files from GitHub Releases) along with `SHA256SUMS.txt`.

If you downloaded split volumes on Linux/WSL, combine them first:

```bash
cat revenant_os_1.2_build22.1.iso.* > revenant_os_1.2_build22.1.iso
```

Verify the checksum before flashing a USB drive:

```bash
sha256sum -c SHA256SUMS.txt
```

Only continue if `sha256sum` prints `OK`.

## 2. Flash to a USB Drive

Use **BalenaEtcher**, **Rufus** (DD Image mode), or `dd` on Linux:

```bash
sudo dd if=revenant_os_1.2_build22.1.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Replace `/dev/sdX` with your actual USB stick device, not a partition like `/dev/sdX1`.

## 3. Boot Your Toughbook & Install to Disk

1. Insert the USB drive and press **F12** (or **F2** to enter BIOS setup) at power-on on your Toughbook CF-52.
2. Select the USB drive to boot into the live session.
3. Run the desktop installer (**Install Revenant OS to Hard Drive**) when you are ready to write to internal disk. You will choose your own username and password during installation.

## 4. First-Run Setup Wizard

On v1.2.0 (Build 22.1), `revenant-first-run` starts automatically on your first login (or later via `/wizard` in `revenant-agent`):
- Select your field roles (`General`, `Ham Radio`, `Mechanic`, `Electronics`, `Sysadmin`, `Field`, `Security`, `Accessibility`, `Rescue`) with pack sizes shown before confirmation.
- Set language, keyboard, units, and time zone.
- Test your microphone and Piper voice.
- Choose `Qwen2.5-Coder-1.5B` (recommended under 6 GB RAM) or `3B` (6 GB RAM and above).
- Review Bugalugs Online, optional Tailscale bridge, SSH (disabled by default on new installs), privacy, and accessibility toggles.
