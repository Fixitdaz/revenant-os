# Revenant OS Release & Upload Plan (Draft)

This document defines the upload plan once SourceForge File Release System (FRS) SFTP service (`frs.sourceforge.net`) is restored, plus the project page text draft for your approval. **Do not upload any file until you approve.**

---

## 1. Release Order & File List

Build `21.2` is skipped. When SourceForge FRS is restored, **v1.2.0 (Build `22.0`)** uploads directly after offline `minisign` signatures are applied:

| Priority | File | Size | SHA-256 | Notes |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `revenant_os_1.2_build22.0.iso` | `3,713,312,768` bytes (~3.46 GiB) | `7d9ebfc40cf8994d3c4b2a31214c7a0978abbc93084f4c1b820c88718f564255` | Upload to SourceForge `v1.2-build22.0/` and set as default download; remove `build18.3` |
| 2 | `SHA256SUMS.txt` + `SHA256SUMS.txt.minisig` | `297` bytes (signed `.minisig` pending Daz) | Verified with `sha256sum -c SHA256SUMS.txt` | Upload alongside ISO |
| 3 | `revenant_os_1.2_build22.0.iso.001` | `1,992,294,400` bytes (~1.86 GiB) | `5d995275648cff45a97dab509f57a4b09dc9c11421c237235737d15d5421176c` | GitHub Releases `v1.2-build22.0` split volume 1 |
| 4 | `revenant_os_1.2_build22.0.iso.002` | `1,721,018,368` bytes (~1.60 GiB) | `611b227eacc1f551f12d8686c6c105e06ad9ca6def953be98b9417813a71eacd` | GitHub Releases `v1.2-build22.0` split volume 2 |

---

## 2. Resumable Upload & Mirror Verification Commands

Upload to SourceForge FRS with `rsync` resume support:

```bash
rsync -avP --partial --progress -e "ssh" \
  revenant_os_1.2_build22.0.iso SHA256SUMS.txt SHA256SUMS.txt.minisig \
  fixitdaz@frs.sourceforge.net:/home/frs/project/revenant-os/v1.2-build22.0/
```

Verify the uploaded mirror after SourceForge finishes syncing:

```bash
curl -fsSL -L "https://sourceforge.net/projects/revenant-os/files/v1.2-build22.0/SHA256SUMS.txt/download" -o /tmp/sf_sums.txt
curl -fsSL -L "https://sourceforge.net/projects/revenant-os/files/v1.2-build22.0/revenant_os_1.2_build22.0.iso/download" | sha256sum
grep "$(sha256sum /tmp/sf_sums.txt >/dev/null && awk '{print $1}' /tmp/sf_sums.txt | head -n1)" /tmp/sf_sums.txt
```

If SourceForge FRS fails again, use GitHub Releases split volumes (`split -b 1900M -d -a 3 <iso> <iso>.`) with `SHA256SUMS.txt` so users can reassemble with `cat *.iso.* > revenant_os.iso && sha256sum -c SHA256SUMS.txt`.

---

## 3. Project Page Text Draft (For Approval Before Posting)

> **Revenant OS: Sovereign, Local-First Agentic Linux for Toughbooks & Field Hardware**
>
> Revenant OS is a rugged Debian-based Linux distribution built for the Panasonic Toughbook CF-52 and compatible x86_64 field laptops. It runs local AI (`llama-server` with Qwen2.5-Coder), offline Whisper speech-to-text, Piper neural voice, and OpenViking local memory with zero cloud dependency.
>
> - **Bugalugs Online (Optional, `Super+B`)**: Connect to your own Meta Muse account at `https://muse.ai` in an isolated Vivaldi profile, or fall back honestly to the local offline Qwen agent when off-grid.
> - **Optional Role Packs (`revenant-packs`)**: Keep the base system lean and add only what your job needs (`ham`, `mechanic`, `electronics`, `sysadmin`, `security`, `field`, `accessibility`, `rescue`) with download sizes shown before you confirm.
> - **Electronics Bench Suite (`/bench`)**: Deterministic resistor, SMD/EIA-96, capacitor, Ohm's law, divider, LED, PCB trace, and RF calculators, curated component and ambiguous SMD marking lookup, offline PDF datasheet indexer, USB serial ID, and bench notes.
> - **Privacy Stance**: Offline local mode sends nothing over the network. Online features (Bugalugs Online, OmniRoute `/cloud`, OTA updates, pack downloads, MOT/VIN lookups, ham callsign lookups, and map downloads) only transmit data when you explicitly use them. Revenant OS original tools, scripts, and docs are MIT licensed; upstream OS packages retain their respective licences.
