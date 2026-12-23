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

    def test_ota_manifest_entries_have_sync_steps_and_match_repo(self):
        sums_path = REPO_ROOT / "OTA-SHA256SUMS"
        ota_text = (REPO_ROOT / "tools" / "revenant-update").read_text(encoding="utf-8")
        entries = verify_mod.parse_sums_file(sums_path)
        self.assertGreaterEqual(len(entries), 57)

        for expected_sha, rel_posix in entries:
            src_file = REPO_ROOT / rel_posix
            self.assertTrue(src_file.is_file(), f"Manifest entry missing from repo: {rel_posix}")
            actual_sha = verify_mod.sha256_file(src_file)
            self.assertEqual(actual_sha, expected_sha, f"Manifest drift for {rel_posix}")
            sys_rel = verify_mod.repo_rel_to_system_rel(rel_posix)
            self.assertIsNotNone(sys_rel, f"No system path mapping for {rel_posix}")

            # Prove tools/revenant-update has a matching sync step for every entry
            if rel_posix.startswith("docs/"):
                doc_name = Path(rel_posix).name
                self.assertIn(doc_name, ota_text, f"Doc {doc_name} missing from revenant-update")
            elif rel_posix.startswith("packs/manifests/"):
                pack_name = Path(rel_posix).stem
                self.assertIn(pack_name, ota_text, f"Pack {pack_name} missing from revenant-update")
            elif rel_posix.startswith("skills/"):
                skill_name = Path(rel_posix).parts[1]
                self.assertIn(skill_name, ota_text, f"Skill {skill_name} missing from revenant-update")
            else:
                self.assertIn(f'"{rel_posix}"', ota_text, f"Asset {rel_posix} missing sync step in revenant-update")

    def test_verify_handles_unreadable_modified_and_missing_without_traceback(self):
        import contextlib
        import io
        from unittest import mock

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

            # 1 missing, 1 modified, 1 unreadable (PermissionError)
            (root / "usr/local/share/doc/revenant-os/18-RELEASE-ENGINEERING.md").unlink()
            (root / "usr/share/revenant/skills/electronics-repair/SKILL.md").write_text("tampered\n", encoding="utf-8")
            unreadable_target = root / "usr/local/bin/revenant-update"

            orig_sha = verify_mod.sha256_file

            def fake_sha(path: Path) -> str:
                if path == unreadable_target:
                    raise PermissionError(13, "Permission denied", str(path))
                return orig_sha(path)

            buf = io.StringIO()
            with mock.patch.object(verify_mod, "sha256_file", side_effect=fake_sha):
                with contextlib.redirect_stdout(buf):
                    rc = verify_mod.cmd_check(sums, root, False, REPO_ROOT / "keys/revenant-release.pub")
            out = buf.getvalue()
            self.assertEqual(rc, 1)
            self.assertIn("MODIFIED:   1", out)
            self.assertIn("MISSING:    1", out)
            self.assertIn("UNREADABLE: 1", out)
            self.assertIn("[UNREADABLE] /usr/local/bin/revenant-update", out)
            self.assertIn("sudo revenant-verify check", out)

    def test_simulated_ota_sync_produces_clean_verify_and_0755_perms(self):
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
                mode = 0o755 if sys_rel.startswith("usr/local/bin/") else 0o644
                dest.chmod(mode)
                self.assertEqual(dest.stat().st_mode & 0o777, mode)

            rc = verify_mod.cmd_check(sums, root, True, REPO_ROOT / "keys/revenant-release.pub")
            self.assertEqual(rc, 0)

    def test_tailscale_disabled_and_os_release_synced_from_version_json(self):
        iso_text = (REPO_ROOT / "rebuild_iso.sh").read_text(encoding="utf-8")
        upd_text = (REPO_ROOT / "tools/revenant-update").read_text(encoding="utf-8")
        ver_data = json.loads((REPO_ROOT / "version.json").read_text(encoding="utf-8"))

        # rebuild_iso.sh installs tailscale, disables tailscaled, sets /var/lib/tailscale 0700, generates /etc/os-release
        self.assertIn("tailscale", iso_text)
        self.assertIn("systemctl disable tailscaled", iso_text)
        self.assertIn("chmod 0700 \"$PATCH_ROOT/var/lib/tailscale\"", iso_text)
        self.assertIn("OSREL_EOF", iso_text)

        # tools/revenant-update installs tailscale disabled only if absent, preserves existing state, and syncs /etc/os-release
        self.assertIn("if ! command -v tailscale >/dev/null 2>&1; then", upd_text)
        self.assertIn("systemctl disable tailscaled", upd_text)
        self.assertIn("chmod 0700 /var/lib/tailscale", upd_text)
        self.assertIn("cp -f /etc/os-release \"$OTA_BACKUP_DIR/os-release\"", upd_text)
        self.assertIn("cp -f \"$BACKUP_DIR/os-release\" /etc/os-release", upd_text)

        # Simulate generating /etc/os-release from version.json
        import sys
        with tempfile.TemporaryDirectory() as td:
            out_osrel = Path(td) / "os-release"
            snippet = (
                'import json, pathlib, sys\n'
                'ver_data = json.loads(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))\n'
                'ver = ver_data["version"]\n'
                'bld = ver_data["build"]\n'
                'pathlib.Path(sys.argv[2]).write_text(\n'
                '    f\'NAME="Revenant OS"\\nVERSION_ID="{ver}"\\nVERSION="{ver} (Build {bld})"\\nPRETTY_NAME="Revenant OS {ver} (Build {bld})"\\nID=revenant\\nID_LIKE=debian\\n\',\n'
                '    encoding="utf-8"\n'
                ')\n'
            )
            subprocess.run(
                [sys.executable, "-c", snippet, str(REPO_ROOT / "version.json"), str(out_osrel)],
                check=True,
            )
            txt = out_osrel.read_text(encoding="utf-8")
            self.assertIn(f'VERSION_ID="{ver_data["version"]}"', txt)
            self.assertIn(f'PRETTY_NAME="Revenant OS {ver_data["version"]} (Build {ver_data["build"]})"', txt)
            self.assertIn("ID=revenant", txt)
            self.assertIn("ID_LIKE=debian", txt)
            self.assertNotIn("Emerald", txt)

    def test_fail2ban_ufw_limit_timezone_and_bridge_sizes(self):
        iso_text = (REPO_ROOT / "rebuild_iso.sh").read_text(encoding="utf-8")
        upd_text = (REPO_ROOT / "tools/revenant-update").read_text(encoding="utf-8")
        bridge_text = (REPO_ROOT / "tools/bugalugs-bridge").read_text(encoding="utf-8")
        wizard_text = (REPO_ROOT / "tools/revenant-first-run").read_text(encoding="utf-8")

        # 1. fail2ban sshd jail uses systemd backend and OTA never overwrites existing jail.local
        for txt in (iso_text, upd_text):
            self.assertIn("backend = systemd", txt)
            self.assertIn("[ ! -f ", txt)
            self.assertIn("jail.local", txt)
        self.assertIn("fail2ban_jail.local", upd_text)

        # 2. UFW uses limit 22/tcp, never plain allow 22/tcp
        self.assertIn("ufw limit 22/tcp", upd_text)
        self.assertNotIn("ufw allow 22/tcp", upd_text)

        # 3. bugalugs-bridge accurate sizes and boot enablement wording
        self.assertIn("41.2 MB", bridge_text)
        self.assertIn("79.1 MB", bridge_text)
        self.assertIn("enables tailscaled on boot", bridge_text)

        # 4. first-run wizard applies timezone without hardcoding Europe/London
        self.assertIn("timedatectl", wizard_text)
        self.assertIn("set-timezone", wizard_text)
        self.assertIn("list_timezones", wizard_text)

    def test_first_run_timezone_picker_and_apply_preserves_ota(self):
        import importlib.util
        from importlib.machinery import SourceFileLoader
        from unittest import mock

        loader = SourceFileLoader("revenant_first_run_tz", str(TOOLS_DIR / "revenant-first-run"))
        spec = importlib.util.spec_from_loader("revenant_first_run_tz", loader)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)

        zones = mod.list_timezones()
        self.assertIn("UTC", zones)
        self.assertGreaterEqual(len(zones), 5)

        with tempfile.TemporaryDirectory() as td:
            agent_cfg = Path(td) / "agent.json"
            with mock.patch.object(mod, "AGENT_CONFIG_PATH", str(agent_cfg)), \
                 mock.patch.object(mod, "MODEL_PREF_SYSTEM_PATH", str(Path(td) / "model_pref")), \
                 mock.patch.object(mod, "detect_system_timezone", return_value="UTC"), \
                 mock.patch("subprocess.run") as m_run:
                # Fresh VM starting on UTC, user picks Europe/London -> timedatectl set-timezone called
                mod.apply_choices({"timezone": "Europe/London", "model_choice": "1.5b", "accessibility": {}})
                cmds = [call.args[0] for call in m_run.call_args_list]
                self.assertTrue(any("timedatectl" in c and "set-timezone" in c and "Europe/London" in c for c in cmds))

            with mock.patch.object(mod, "AGENT_CONFIG_PATH", str(agent_cfg)), \
                 mock.patch.object(mod, "MODEL_PREF_SYSTEM_PATH", str(Path(td) / "model_pref")), \
                 mock.patch.object(mod, "detect_system_timezone", return_value="Europe/London"), \
                 mock.patch("subprocess.run") as m_run:
                # Existing install already on Europe/London -> timedatectl set-timezone NOT called
                mod.apply_choices({"timezone": "Europe/London", "model_choice": "1.5b", "accessibility": {}})
                cmds = [call.args[0] for call in m_run.call_args_list]
                self.assertFalse(any("set-timezone" in c for c in cmds))


if __name__ == "__main__":
    unittest.main()
