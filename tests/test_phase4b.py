#!/usr/bin/env python3
"""Unit and integration tests for Revenant OS Phase 4B Release Preparation & Wiki Drafts.

Author: fixitdaztv
Date: 2026-12-19
"""

from __future__ import annotations

import importlib.machinery
import importlib.util
import json
import shutil
import subprocess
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
security_mod = load_tool_module("revenant-security")
build_rec_mod = load_tool_module("revenant-build-record")


class TestPhase4B(unittest.TestCase):
    def test_minisign_unsigned_and_invalid_refused(self):
        with tempfile.TemporaryDirectory() as td:
            td_path = Path(td)
            sums = td_path / "TESTSUMS"
            sums.write_text("abc  foo\n", encoding="utf-8")
            pub_example = REPO_ROOT / "keys" / "revenant-release.pub.example"

            # 1. Missing .minisig -> honest UNSIGNED (returns ok=True so SHA-256 can still proceed)
            ok, msg = verify_mod.verify_minisign_signature(sums, pub_example)
            self.assertTrue(ok)
            self.assertIn("UNSIGNED", msg)

            # 2. Present .minisig with placeholder key -> MUST refuse (ok=False)
            sig = td_path / "TESTSUMS.minisig"
            sig.write_text("untrusted comment: fake\nRWQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA==\n", encoding="utf-8")
            ok2, msg2 = verify_mod.verify_minisign_signature(sums, pub_example)
            self.assertFalse(ok2)
            self.assertIn("REFUSED", msg2)

            # 3. If minisign is installed, test throwaway keypair sign + verify + tamper fail
            if shutil.which("minisign"):
                pub = td_path / "throwaway.pub"
                sec = td_path / "throwaway.key"
                subprocess.run(
                    ["minisign", "-G", "-W", "-p", str(pub), "-s", str(sec)],
                    check=True,
                    capture_output=True,
                )
                subprocess.run(
                    ["minisign", "-S", "-s", str(sec), "-m", str(sums)],
                    input=b"\n",
                    check=True,
                    capture_output=True,
                )
                ok3, msg3 = verify_mod.verify_minisign_signature(sums, pub)
                self.assertTrue(ok3, msg3)
                self.assertIn("VERIFIED", msg3)

                # Tamper the signed file
                sums.write_text("def  tampered\n", encoding="utf-8")
                ok4, msg4 = verify_mod.verify_minisign_signature(sums, pub)
                self.assertFalse(ok4)
                self.assertIn("FAILED", msg4)

    def test_ssh_three_states_and_hardening(self):
        with tempfile.TemporaryDirectory() as td:
            sshd_dir = Path(td)
            (sshd_dir / "sshd_config").write_text("Port 22\n", encoding="utf-8")

            # Disabled service
            s_dis = security_mod.check_ssh_config(sshd_dir=str(sshd_dir), service_override="inactive")
            self.assertIn("DISABLED", s_dis)

            # Enabled with password login
            s_pw = security_mod.check_ssh_config(sshd_dir=str(sshd_dir), service_override="active")
            self.assertIn("ENABLED WITH PASSWORD LOGIN", s_pw)
            self.assertIn("revenant-security ssh harden", s_pw)

            # Apply hardening into temp sshd_dir
            rc = security_mod.manage_ssh("harden", yes=True, sshd_dir=str(sshd_dir), dry_run=True)
            self.assertEqual(rc, 0)
            dropin = sshd_dir / "sshd_config.d" / "99-revenant-hardening.conf"
            self.assertTrue(dropin.is_file())
            txt = dropin.read_text(encoding="utf-8")
            self.assertIn("PasswordAuthentication no", txt)
            self.assertIn("PermitRootLogin no", txt)

            # Enabled key-only
            s_key = security_mod.check_ssh_config(sshd_dir=str(sshd_dir), service_override="active")
            self.assertIn("ENABLED (key-only", s_key)

    def test_new_install_disables_ssh_and_ota_preserves_existing(self):
        iso_sh = (REPO_ROOT / "rebuild_iso.sh").read_text(encoding="utf-8")
        ota_sh = (REPO_ROOT / "tools" / "revenant-update").read_text(encoding="utf-8")
        self.assertIn("systemctl disable ssh ssh.socket", iso_sh)
        self.assertNotIn("systemctl disable ssh", ota_sh)

    def test_build_record_generator(self):
        with tempfile.TemporaryDirectory() as td:
            out_dir = Path(td) / "br"
            rc = build_rec_mod.generate_build_record(REPO_ROOT, out_dir, models_dir=Path(td) / "no_models", squashfs_bytes=3629256704)
            self.assertEqual(rc, 0)
            data = json.loads((out_dir / "build-record.json").read_text(encoding="utf-8"))
            self.assertEqual(data["squashfs_bytes"], 3629256704)
            self.assertFalse(data["reproducibility"]["is_bit_for_bit_reproducible"])
            md = (out_dir / "BUILD-RECORD.md").read_text(encoding="utf-8")
            self.assertIn("Reproducibility Assessment", md)

    def test_wiki_and_release_drafts_present(self):
        expected_wiki = [
            "Home.md", "Installation.md", "Bugalugs-Online.md", "Packs.md",
            "Electronics-Bench.md", "Health-and-Security.md", "Field-Tools.md",
            "Accessibility.md", "Backup-and-Rescue.md", "Updates-and-Rollback.md",
            "Privacy.md", "Troubleshooting.md", "FAQ.md",
        ]
        for w in expected_wiki:
            self.assertTrue((REPO_ROOT / "wiki" / w).is_file(), f"Missing wiki draft: {w}")
        self.assertTrue((REPO_ROOT / "CHANGELOG.md").is_file())
        self.assertTrue((REPO_ROOT / "docs" / "19-VM-TEST-CHECKLIST.md").is_file())
        self.assertTrue((REPO_ROOT / "docs" / "20-RELEASE-PLAN.md").is_file())


if __name__ == "__main__":
    unittest.main()
