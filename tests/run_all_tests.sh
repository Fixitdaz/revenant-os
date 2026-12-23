#!/usr/bin/env bash
# Automated verification runner for Revenant OS (Phases 1-4B).
# Author: fixitdaztv
# Date: 2026-12-19
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "=== [1/7] Bash syntax checks ==="
bash -n rebuild_iso.sh tools/revenant-update tools/bugalugs tools/bugalugs-bridge tests/run_all_tests.sh

echo "=== [2/7] Python syntax checks ==="
python3 -m py_compile \
  tools/revenant-packs tools/revenant-first-run tools/revenant-bench \
  tools/revenant-health tools/revenant-security tools/revenant-models \
  tools/revenant-field tools/revenant-a11y tools/revenant-backup \
  tools/revenant-bugreport tools/revenant-verify tools/revenant-sbom \
  tools/revenant-build-record \
  tests/test_revenant_bench.py tests/test_phase3a.py tests/test_phase3b.py \
  tests/test_phase4a.py tests/test_phase4b.py

echo "=== [3/7] Embedded revenant-agent SHA-256 parity ==="
python3 - << 'PY'
import hashlib, pathlib, re
def extract_agent(path):
    txt = pathlib.Path(path).read_text(encoding="utf-8")
    m = re.search(r"cat\s*<<\s*'AGENT_EOF'[^\n]*\n(.*?)\nAGENT_EOF\n", txt, re.S)
    assert m, f"AGENT_EOF not found in {path}"
    return m.group(1)
ha = hashlib.sha256(extract_agent("rebuild_iso.sh").encode()).hexdigest()
hb = hashlib.sha256(extract_agent("tools/revenant-update").encode()).hexdigest()
print("AGENT_EOF SHA-256:", ha)
assert ha == hb, f"AGENT_EOF mismatch: {ha} != {hb}"
PY

echo "=== [4/7] Checksum manifest verification ==="
sha256sum -c OTA-SHA256SUMS >/dev/null
(cd packs && sha256sum -c checksums.sha256 >/dev/null)
echo "OTA-SHA256SUMS and packs/checksums.sha256 verified."

echo "=== [5/7] Python unit & integration suites ==="
python3 -m unittest -v \
  tests/test_phase4b.py \
  tests/test_phase4a.py \
  tests/test_phase3b.py \
  tests/test_phase3a.py \
  tests/test_revenant_bench.py

echo "=== [6/7] Em-dash & private key checks ==="
python3 - << 'PY'
import pathlib
paths = [
    pathlib.Path("CHANGELOG.md"),
    pathlib.Path("docs/10-BETA-ROADMAP.md"),
    pathlib.Path("docs/18-RELEASE-ENGINEERING.md"),
    pathlib.Path("docs/19-VM-TEST-CHECKLIST.md"),
    pathlib.Path("docs/20-RELEASE-PLAN.md"),
    *sorted(pathlib.Path("wiki").glob("*.md")),
]
for p in paths:
    t = p.read_text(encoding="utf-8")
    assert "\u2014" not in t, f"Em dash found in {p}"
print(f"Zero em-dashes verified across {len(paths)} docs & wiki drafts.")
PY
if grep -rnE "BEGIN (OPENSSH|RSA|EC|PGP|MINISIGN) PRIVATE KEY" tools/ docs/ packs/ keys/ wiki/ rebuild_iso.sh 2>/dev/null; then
  echo "ERROR: Private key detected!" >&2
  exit 1
fi

echo "=== [7/7] version.json guard ==="
python3 - << 'PY'
import json, pathlib
v = json.loads(pathlib.Path("version.json").read_text(encoding="utf-8"))
assert v["version"] == "1.2.0" and v["build"] in ("22.0", "22.1"), f"Unexpected version.json: {v}"
print(f"version.json verified: {v['version']} Build {v['build']}")
PY
echo "All automated checks passed."
