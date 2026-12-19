# Revenant OS Release Engineering, Verification & SBOM

This document covers checksum verification for ISO and OTA downloads, the automated Software Bill of Materials (SBOM), the MIT licence correction, the ISO size budget, and the Phase 4A design reviews for detached update signing and SSH defaults.

---

## 1. Checksum Verification for Downloads and Installed Files

### Verifying Downloaded ISOs and Packs

Verify your downloaded ISO or split archive with `sha256sum -c` before writing it to USB:

```bash
sha256sum -c SHA256SUMS.txt
```

Verify pack manifests and the electronics database:

```bash
cd packs && sha256sum -c checksums.sha256
```

### Checksum-Verified OTA Updates (`revenant-update`)

Every OTA asset downloaded by `revenant-update` (including self-updates to `/usr/local/bin/revenant-update`, agent tools, pack manifests, desktop entries, skills, and documentation) is downloaded to a temporary file and verified against `OTA-SHA256SUMS` before it is copied to a live path or executed:

- On any SHA-256 mismatch, `revenant-update` deletes the temporary file, leaves your existing working file untouched, and refuses to run unverified code.
- Large binaries and GGUF models download to `.part` temporary files using `curl -C -` resume and move atomically into place only after completion.
- Each run writes a local verification record to `/var/lib/revenant/last-verified-update.json`.

### Verifying Installed Files (`revenant-verify` / `/verify`)

Check installed Revenant OS files against `/usr/share/revenant/OTA-SHA256SUMS` at any time from a terminal or inside `revenant-agent` (`/verify`):

```bash
revenant-verify check
revenant-verify check --check-unexpected
```

> [!NOTE]
> **Honest Trust Boundary:** Fetching `OTA-SHA256SUMS` from the same GitHub repository as the files protects you against network corruption, mirror glitches, and partial downloads. It does not protect against a compromised repository or account. Detached cryptographic signatures (designed in Section 2) address that threat once approved.

---

## 2. Detached Signature Design Report (For Approval)

No signing keys have been generated, and no private keys exist in the repository, ISO, or OTA payload. Two candidate designs are presented for your approval before Phase 4B or key creation:

| Criterion | Option A: `minisign` (Recommended) | Option B: `gpgv` / `gpg` (GnuPG) |
| :--- | :--- | :--- |
| **Binary / Footprint** | Tiny standalone binary (~45 KB) or ~150 KB package; zero daemon overhead | Already common in Debian (`gpgv` ~220 KB, full `gnupg` ~7 MB) |
| **Public Key Format** | Single 1-line Base64 public key shipped in `/etc/revenant/minisign.pub` | Binary or ASCII-armoured keyring in `/usr/share/keyrings/revenant.gpg` |
| **Verification UX** | `minisign -Vm OTA-SHA256SUMS -P <pubkey>` | `gpgv --keyring /usr/share/keyrings/revenant.gpg OTA-SHA256SUMS.asc OTA-SHA256SUMS` |
| **Offline Key Safety** | Private key stays offline on your air-gapped USB or hardware token; pass-phrase protected | Private master key offline; subkey used for signing |
| **Rotation** | Ship new `minisign.pub` signed by the previous key before retiring the old key | Standard OpenPGP key expiry and revocation certificate |

Recommendation: **Option A (`minisign`)** for OTA manifests and ISO `SHA256SUMS.txt` because it has minimal dependencies, one-line public keys, and zero keyring state corruption risk on field Toughbooks.

### Minisign Key Generation, Storage, Rotation & Recovery

1. **Generate the release keypair offline** (only when you are ready to cut a signed release; never commit `minisign.key` to git, ISO, or CI):
   ```bash
   minisign -G -p keys/revenant-release.pub -s /media/usb-vault/revenant-release.key
   ```
2. **Sign checksum manifests offline**:
   ```bash
   minisign -Sm OTA-SHA256SUMS -s /media/usb-vault/revenant-release.key
   minisign -Sm SHA256SUMS.txt -s /media/usb-vault/revenant-release.key
   minisign -Sm packs/checksums.sha256 -s /media/usb-vault/revenant-release.key
   ```
3. **Backup & Offline Storage**: Keep encrypted copies of `revenant-release.key` on two separate offline USB drives stored in different physical locations, and record the passphrase securely offline.
4. **Key Rotation**: Before retiring an old key, publish the new `/etc/revenant/minisign.pub` in an OTA update signed by the **old** key, wait one release cycle, then switch new signatures to the new key.
5. **Loss or Compromise**: If the private key is lost or suspected compromised, immediately publish a security notice on GitHub and SourceForge, stop signing with the compromised key, generate a new keypair offline, ship the updated public key in a new ISO, and direct users to verify the new key fingerprint out-of-band.

---

## 3. SBOM and MIT Licence Correction

Run `revenant-sbom` (or let `rebuild_iso.sh` generate `/usr/local/share/doc/revenant-os/sbom/`) to produce:
- `SBOM.md`: Human-readable inventory separating Revenant OS original MIT components from optional role packs and upstream Debian packages
- `sbom-spdx.json`: Machine-readable SPDX 2.3 JSON document
- `LICENCE-SUMMARY.md`: Breakdown flagging non-free, proprietary, or unclear components (`vivaldi-stable`, `bitwarden`, and non-free Wi-Fi/graphics firmware blobs)

**Licence Correction Note:** The repository root `LICENSE` file previously contained GPL-3.0, while `README.md` and the SourceForge project page both specified the MIT License. `LICENSE` has been corrected to **MIT (`Copyright (c) 2026 fixitdaztv`)** for Revenant OS original configuration files, build scripts, custom tools, and documentation. This is a correction to match your intended licence, not a relicensing of upstream Linux kernel, Debian, or third-party software, which remain under their own licences.

---

## 4. ISO Size Budget and Deferred Trim Candidates

ISO-9660 enforces a hard **4.0 GiB (`4,294,967,295` bytes)** single-file ceiling on `live/filesystem.squashfs`. On Build 21.2 (`3,629,256,704` bytes / `3.38 GiB`), headroom is ~634.9 MiB.

`rebuild_iso.sh` now enforces an automated SquashFS budget check on every build:
- **Warn threshold**: `3.50 GiB` (`3,758,096,384` bytes)
- **Fail threshold**: `3.85 GiB` (`4,133,906,022` bytes)

All `apt-get purge` trim candidates remain **deferred** until reverse dependencies and runtime behaviour can be proved inside the Debian 12 ISO chroot or a live VM, one package at a time:
- `nodejs` dpkg (`187.3 MB`) vs `/opt/node/bin/node` (`119.1 MB`)
- `pocketsphinx-en-us` (`36.1 MB`) and `libflite1` (`26.9 MB`)
- User-facing candidates awaiting your pack-move decision: `bitwarden` (`394.9 MB`), `libreoffice-*` (`~239 MB`), `gcc-12`/`g++-12` (`~135 MB`), `libwireshark16` (`108.3 MB`), and `vlc-l10n` (`42.1 MB`)

---

## 5. SSH Default Security Trade-Off Review (No Change in 4A)

Phase 3A observed `openssh-server` enabled with password authentication allowed by default behind UFW (`22/tcp` open). No SSH default was altered in Phase 4A. Choose one option for Phase 4B:

| Option | Field-Use Trade-Off | First-Run Wizard & Security Dashboard Wording |
| :--- | :--- | :--- |
| **A: Installed, disabled by default** | Safest out of the box; zero listening SSH port until you turn it on. Risk: headless field users must enable SSH locally first. | *"SSH server is installed but turned off. Enable it only when you need remote access."* |
| **B: Enabled, key-only login** | Blocks password brute-forcing while keeping SSH ready. Risk: can lock out a field user who did not stage an SSH key before travelling. | *"SSH is active with SSH keys only (password login disabled)."* |
| **C: Leave as-is (enabled + password + UFW)** | Never locks out a field user with a fresh install and no key. Risk: relies on a strong user password on shared networks. | *"SSH is active with password login allowed behind UFW. Switch to key-only login before using untrusted Wi-Fi."* |

**Confirmed Phase 4B Policy:** New ISO installs keep `openssh-server` installed but **disabled by default**. Enabling SSH via `revenant-first-run` or `sudo revenant-security ssh enable` configures key-only login (`PasswordAuthentication no`, `PermitRootLogin no`) and `ufw limit 22/tcp`. Existing machines upgrading via `sudo revenant-update` keep their current SSH configuration untouched.

### Adding an SSH Key, Testing Before Closing, & Local Recovery

1. **Add your public key** on the Toughbook:
   ```bash
   mkdir -p ~/.ssh && chmod 700 ~/.ssh
   cat your_key.pub >> ~/.ssh/authorized_keys
   chmod 600 ~/.ssh/authorized_keys
   ```
2. **Enable key-only SSH**:
   ```bash
   sudo revenant-security ssh enable
   ```
3. **Test login in a second terminal before closing your local session**:
   ```bash
   ssh <user>@<toughbook-ip>
   ```
4. **If you lose your SSH key**: Log in directly at the Toughbook keyboard/screen (local console login is unaffected), add your new public key to `~/.ssh/authorized_keys`, or disable SSH with `sudo revenant-security ssh disable`.

---

## 6. Build Records & Reproducibility Status

`revenant-build-record` records the git commit, branch, UTC date, `version.json`, builder environment, `dpkg` manifest SHA-256, local GGUF model SHA-256 checksums, and SquashFS byte count into `build-record.json` and `BUILD-RECORD.md`.

Current builds are **traceable**, not yet **bit-for-bit reproducible** because live Debian APT repositories, filesystem timestamps, and upstream binary downloads (`llama-server`, Whisper, Piper, Qwen GGUFs) vary between build dates. Achieving bit-for-bit reproducibility requires pinning `snapshot.debian.org`, clamping `SOURCE_DATE_EPOCH`, and pinning SHA-256 checksums for all upstream downloads.
