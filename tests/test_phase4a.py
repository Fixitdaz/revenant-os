#!/usr/bin/env python3
"""Unit and integration tests for Revenant OS Phase 4A Release Engineering.

Author: fixitdaztv
Date: 2026-12-19
"""

from __future__ import annotations

import hashlib
import importlib.machinery
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parent.parent
TOOLS_DIR = REPO_ROOT / "tools"


def load_tool_module(name: str):
    path = TOOLS_DIR / name
    loader = importlib.machinery.SourceFileLoader(name.replace("-", "_"), str(path))
    spec = importlib.util.spec_from_loader(name.replace("-", "_"), loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


verify_mod = load_tool_module("revenant-verify")
sbom_mod = load_tool_module("revenant-sbom")


class TestPhase4AVerification(unittest.TestCase):
    def test_license_is_mit_with_fixitdaztv_copyright(self):
        lic_text = (REPO_ROOT / "LICENSE").read_text(encoding="utf-8")
        self.assertIn("MIT License", lic_text)
        self.assertIn("Copyright (c) 2026 fixitdaztv", lic_text)
        self.assertNotIn("GNU GENERAL PUBLIC LICENSE", lic_text)

    def test_sha256sums_pass(self):
        res_ota = subprocess.run(["sha256sum", "-c", "OTA-SHA256SUMS"], cwd=REPO_ROOT, capture_output=True, text=True, check=False)
        self.assertEqual(res_ota.returncode, 0, res_ota.stdout + res_ota.stderr)
        res_packs = subprocess.run(["sha256sum", "-c", "checksums.sha256"], cwd=REPO_ROOT / "packs", capture_output=True, text=True, check=False)
        self.assertEqual(res_packs.returncode, 0, res_packs.stdout + res_packs.stderr)

    def test_revenant_verify_clean_and_tamper_detection(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            sums = REPO_ROOT / "OTA-SHA256SUMS"
            entries = verify_mod.parse_sums_file(sums)
            for _sha, rel_posix in entries:
                sys_rel = verify_mod.repo_rel_to_system_rel(rel_posix)
                if not sys_rel:
                    continue
                dest = root / sys_rel
                dest.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(REPO_ROOT / rel_posix, dest)

            self.assertEqual(verify_mod.cmd_check(sums, root, True, REPO_ROOT / "keys/revenant-release.pub"), 0)

            # Deliberately tamper with one installed file
            tampered = root / "usr/local/bin/revenant-verify"
            tampered.write_text("# tampered\n", encoding="utf-8")
            self.assertEqual(verify_mod.cmd_check(sums, root, True, REPO_ROOT / "keys/revenant-release.pub"), 1)

    def test_corrupted_ota_download_refused_and_live_preserved(self):
        with tempfile.TemporaryDirectory() as td:
            td_path = Path(td)
            remote_dir = td_path / "remote"
            (remote_dir / "tools").mkdir(parents=True)
            live_file = td_path / "live_tool"
            live_file.write_text("WORKING_LIVE_TOOL\n", encoding="utf-8")

            good_bytes = b"NEW_VERIFIED_TOOL\n"
            expected_sha = hashlib.sha256(good_bytes).hexdigest()
            sums_file = td_path / "OTA-SHA256SUMS"
            sums_file.write_text(f"{expected_sha}  tools/demo-tool\n", encoding="utf-8")

            # Serve corrupted payload over file://
            (remote_dir / "tools" / "demo-tool").write_bytes(b"CORRUPTED_PAYLOAD\n")

            # Extract verify/atomic/sync functions from tools/revenant-update cleanly
            script = f"""
set -euo pipefail
OTA_SUMS_FILE="{sums_file}"
OTA_VERIFIED_OK=0
OTA_VERIFY_FAILED=0
OTA_FAILED_FILES=""
RAW_BASE="file://{remote_dir}"
RAW_FALLBACK="file://{remote_dir}"
REPO_ROOT_LOCAL=""
REVENANT_RAW_BASE_OVERRIDE="file://{remote_dir}"
RED=""; RESET=""
eval "$(sed -n '/^atomic_curl_download()/,/^echo -e .*Testing internet/p' "{TOOLS_DIR / 'revenant-update'}" | sed '$d')"
eval "$(sed -n '/^sync_bugalugs_asset()/,/^}}/p' "{TOOLS_DIR / 'revenant-update'}")"
if sync_bugalugs_asset "tools/demo-tool" "{live_file}" "0755"; then
  echo "ERROR: corrupted asset succeeded!" >&2
  exit 9
fi
"""
            res = subprocess.run(["bash", "-c", script], capture_output=True, text=True, check=False)
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertIn("SHA-256 mismatch", res.stderr)
            self.assertEqual(live_file.read_text(encoding="utf-8"), "WORKING_LIVE_TOOL\n")

    def test_partial_download_does_not_overwrite_live_file(self):
        with tempfile.TemporaryDirectory() as td:
            td_path = Path(td)
            live_file = td_path / "model.gguf"
            live_file.write_text("INTACT_EXISTING_MODEL\n", encoding="utf-8")
            script = f"""
set -euo pipefail
eval "$(sed -n '/^atomic_curl_download()/,/^}}/p' "{TOOLS_DIR / 'revenant-update'}")"
if atomic_curl_download "file:///nonexistent_path_404.gguf" "{live_file}" resume; then
  exit 9
fi
"""
            res = subprocess.run(["bash", "-c", script], capture_output=True, text=True, check=False)
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertEqual(live_file.read_text(encoding="utf-8"), "INTACT_EXISTING_MODEL\n")
            self.assertFalse((td_path / "model.gguf.part").exists())

    def test_sbom_generation_and_licence_separation(self):
        with tempfile.TemporaryDirectory() as td:
            td_path = Path(td)
            fake_status = td_path / "dpkg_status"
            fake_status.write_text(
                "Package: bash\nStatus: install ok installed\nSection: shells\nInstalled-Size: 5000\nVersion: 5.2\n\n"
                "Package: vivaldi-stable\nStatus: install ok installed\nSection: non-free/web\nInstalled-Size: 454500\nVersion: 7.0\n\n",
                encoding="utf-8",
            )
            out_dir = td_path / "sbom"
            rc = sbom_mod.generate_sbom(REPO_ROOT, out_dir, fake_status)
            self.assertEqual(rc, 0)
            spdx = json.loads((out_dir / "sbom-spdx.json").read_text(encoding="utf-8"))
            self.assertEqual(spdx["spdxVersion"], "SPDX-2.3")
            lic_sum = (out_dir / "LICENCE-SUMMARY.md").read_text(encoding="utf-8")
            self.assertIn("vivaldi-stable", lic_sum)
            self.assertIn("MIT License", lic_sum)
            sbom_md = (out_dir / "SBOM.md").read_text(encoding="utf-8")
            self.assertIn("Revenant OS Original Components (MIT License)", sbom_md)
            self.assertIn("`bash`", sbom_md)

    def test_iso_size_budget_thresholds(self):
        iso_sh = REPO_ROOT / "rebuild_iso.sh"
        func_script = f"""
set -euo pipefail
eval "$(sed -n '/^check_iso_size_budget()/,/^}}/p' "{iso_sh}")"
check_iso_size_budget /dev/null
"""
        # 3.38 GiB -> OK
        env_ok = os.environ.copy()
        env_ok["REVENANT_TEST_SQUASHFS_BYTES"] = "3629256704"
        r_ok = subprocess.run(["bash", "-c", func_script], env=env_ok, capture_output=True, text=True, check=False)
        self.assertEqual(r_ok.returncode, 0, r_ok.stderr)
        self.assertNotIn("WARNING:", r_ok.stderr)

        # 3.60 GiB -> WARN (exit 0)
        env_warn = os.environ.copy()
        env_warn["REVENANT_TEST_SQUASHFS_BYTES"] = "3865470566"
        r_warn = subprocess.run(["bash", "-c", func_script], env=env_warn, capture_output=True, text=True, check=False)
        self.assertEqual(r_warn.returncode, 0, r_warn.stderr)
        self.assertIn("WARNING:", r_warn.stderr)

        # 3.90 GiB -> FAIL (exit 1)
        env_fail = os.environ.copy()
        env_fail["REVENANT_TEST_SQUASHFS_BYTES"] = "4187593113"
        r_fail = subprocess.run(["bash", "-c", func_script], env=env_fail, capture_output=True, text=True, check=False)
        self.assertEqual(r_fail.returncode, 1)
        self.assertIn("ERROR:", r_fail.stderr)


if __name__ == "__main__":
    unittest.main()
