# Revenant OS Build Record (1.2.0 Build 22.0)

- **Generated (UTC)**: `2026-12-19T14:50:40Z`
- **Git Commit**: `unavailable` (`branch: unavailable`, `dirty: False`)
- **Builder Environment**: `Linux 5.10.102.1-microsoft-standard-WSL2 (x86_64)`, Python `3.13.7`
- **Debian Packages**: `1426` (manifest SHA-256: `395e4eaf24797eddf99adfeb23992366165b063180fd87307880465b7713f481`)
- **SquashFS Bytes**: `3629420544`

## Local Models

- `qwen2.5-coder-1.5b-instruct-q4_k_m.gguf`: `1117320768` bytes | SHA-256 `cc324af070c2ecbfd324a30884d2f951a7ff756aba85cb811a6ec436933bb046`

## Reproducibility Assessment (Honest Status)

Current builds are **traceable** (exact git commit, package list hash, and SHA-256 manifests recorded), **not yet bit-for-bit reproducible**.

To reach full bit-for-bit reproducibility in future releases:
- Pin a Debian snapshot (`snapshot.debian.org`) or local `apt-mirror`
- Clamp filesystem mtimes with `SOURCE_DATE_EPOCH` passed to `mksquashfs -all-time` and `xorriso`
- Pin SHA-256 digests for all external upstream downloads (`llama-server`, Whisper, Piper, Qwen GGUF)
