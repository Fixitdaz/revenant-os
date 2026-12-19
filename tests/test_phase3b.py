#!/usr/bin/env python3
"""Unit and integration tests for Revenant OS Phase 3B tools.

Author: fixitdaztv
Date: 2026-12-19
"""

from __future__ import annotations

import importlib.machinery
import importlib.util
import json
import os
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


field_mod = load_tool_module("revenant-field")
a11y_mod = load_tool_module("revenant-a11y")
backup_mod = load_tool_module("revenant-backup")
bugreport_mod = load_tool_module("revenant-bugreport")


class TestPhase3BField(unittest.TestCase):
    def test_maidenhead_roundtrip_and_bearing(self):
        grid = field_mod.latlon_to_maidenhead(51.5074, -0.1278, 6)
        self.assertEqual(grid, "IO91wm")
        lat, lon = field_mod.maidenhead_to_latlon("IO91wm")
        self.assertAlmostEqual(lat, 51.52, delta=0.1)
        self.assertAlmostEqual(lon, -0.12, delta=0.15)
        dist_km, brg = field_mod.haversine_km_and_bearing(51.5074, -0.1278, 53.4808, -2.2426)
        self.assertGreater(dist_km, 250.0)
        self.assertLess(dist_km, 275.0)
        self.assertGreater(brg, 315.0)
        self.assertLess(brg, 340.0)

    def test_solar_estimator_and_invalid_input(self):
        res = field_mod.estimate_solar_and_battery(60, 4.0, 62, 20)
        self.assertEqual(res["daily_harvest_wh"], 180.0)
        self.assertEqual(res["usable_battery_wh"], 52.7)
        self.assertEqual(res["runtime_hours"], 2.63)
        with self.assertRaises(ValueError):
            field_mod.estimate_solar_and_battery(60, 4.0, 0, 20)

    def test_gps_unavailable_honest(self):
        # In WSL without gpsd hardware, gps must report unavailable and never fake/stale coords
        res = field_mod.query_live_gps(timeout_s=1)
        self.assertFalse(res["available"])
        self.assertIn("reason", res)

    def test_firstaid_disclaimer(self):
        proc = subprocess.run(
            [sys.executable, str(TOOLS_DIR / "revenant-field"), "firstaid", "bleeding"],
            capture_output=True,
            text=True,
            check=True,
        )
        self.assertIn("does not replace certified first-aid training", proc.stdout)
        self.assertIn("SEVERE BLEEDING", proc.stdout)


class TestPhase3BA11y(unittest.TestCase):
    def test_voice_first_toggle_and_off_all(self):
        with tempfile.TemporaryDirectory() as td:
            old_state = a11y_mod.FIRST_RUN_STATE
            a11y_mod.FIRST_RUN_STATE = Path(td) / "first-run.json"
            try:
                rc = a11y_mod.main(["on", "voice-first"])
                self.assertEqual(rc, 0)
                data = json.loads(a11y_mod.FIRST_RUN_STATE.read_text(encoding="utf-8"))
                self.assertTrue(data["voice_first"])

                rc = a11y_mod.main(["off", "all"])
                self.assertEqual(rc, 0)
                data = json.loads(a11y_mod.FIRST_RUN_STATE.read_text(encoding="utf-8"))
                self.assertFalse(data["voice_first"])
            finally:
                a11y_mod.FIRST_RUN_STATE = old_state


class TestPhase3BBackupAndBugReport(unittest.TestCase):
    def test_usb_backup_verify_and_restore_instructions(self):
        with tempfile.TemporaryDirectory() as td:
            home_dir = Path(td) / "home"
            usb_dir = Path(td) / "usb"
            docs_dir = home_dir / "Documents"
            notes_dir = home_dir / "notes"
            docs_dir.mkdir(parents=True)
            notes_dir.mkdir(parents=True)
            usb_dir.mkdir(parents=True)
            (docs_dir / "field_log.txt").write_text("CF-52 field test ok\n", encoding="utf-8")
            (notes_dir / "bench.md").write_text("# Bench Note\nCap 102 = 1 nF\n", encoding="utf-8")

            old_groups = backup_mod.DEFAULT_BACKUP_GROUPS
            backup_mod.DEFAULT_BACKUP_GROUPS = {
                "documents": [docs_dir],
                "notes": [notes_dir],
            }
            try:
                rc = backup_mod.main(["usb", "--target", str(usb_dir), "--include", "documents,notes", "--yes"])
                self.assertEqual(rc, 0)
            finally:
                backup_mod.DEFAULT_BACKUP_GROUPS = old_groups

            backups = list(usb_dir.glob("revenant-backup-*"))
            self.assertEqual(len(backups), 1)
            bdir = backups[0]
            self.assertTrue((bdir / "SHA256SUMS.txt").exists())
            self.assertTrue((bdir / "RESTORE-INSTRUCTIONS.txt").exists())
            sums_text = (bdir / "SHA256SUMS.txt").read_text(encoding="utf-8")
            self.assertIn("documents/Documents/field_log.txt", sums_text)
            self.assertIn("notes/notes/bench.md", sums_text)

    def test_image_refuses_block_device_without_flag(self):
        with tempfile.TemporaryDirectory() as td:
            src = Path(td) / "src.img"
            src.write_bytes(b"abc")
            rc = backup_mod.main(["image", str(src), "/dev/sda", "--yes"])
            self.assertEqual(rc, 2)

    def test_bugreport_sanitises_sensitive_data(self):
        sample = (
            "User fixitdaz at /home/fixitdaz/Documents\n"
            "IP 192.168.1.45 and localhost 127.0.0.1\n"
            "Authorization: Bearer abcdef1234567890\n"
            "API sk-live1234567890abcdef token=secretval99 cookie=sess123 password=mysecret\n"
        )
        cleaned = bugreport_mod.sanitise_text(sample, extra_usernames=["fixitdaz"])
        self.assertNotIn("fixitdaz", cleaned)
        self.assertNotIn("192.168.1.45", cleaned)
        self.assertIn("127.0.0.1", cleaned)
        self.assertNotIn("abcdef1234567890", cleaned)
        self.assertNotIn("sk-live1234567890abcdef", cleaned)
        self.assertNotIn("secretval99", cleaned)
        self.assertNotIn("sess123", cleaned)
        self.assertNotIn("mysecret", cleaned)

    def test_first_run_step8_offers_accessibility_pack(self):
        text = (TOOLS_DIR / "revenant-first-run").read_text(encoding="utf-8")
        self.assertIn("Optional Accessibility pack (~12 MB DL / ~58 MB disk)", text)
        self.assertNotIn("will arrive in the optional Phase 3", text)

    def test_first_run_roles_field_pack_totals_and_no_stale_text(self):
        import importlib.util
        from importlib.machinery import SourceFileLoader

        loader = SourceFileLoader("revenant_first_run_mod", str(TOOLS_DIR / "revenant-first-run"))
        spec = importlib.util.spec_from_loader("revenant_first_run_mod", loader)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)

        role_map = {rid: pack_id for rid, _, pack_id, _ in mod.ROLES}
        self.assertIn("general", role_map)
        for expected_pack in ("ham", "mechanic", "electronics", "sysadmin", "field", "security", "accessibility", "rescue"):
            self.assertEqual(role_map.get(expected_pack), expected_pack)
        for removed_role in ("maker", "creator", "education", "small-business"):
            self.assertNotIn(removed_role, role_map)

        pack_sizes = mod.get_pack_sizes()
        self.assertEqual(pack_sizes["field"], (5, 11))
        self.assertEqual(pack_sizes["accessibility"], (12, 58))
        self.assertEqual(pack_sizes["security"], (18, 45))
        self.assertEqual(pack_sizes["rescue"], (2, 7))
        self.assertEqual(pack_sizes["electronics"], (22, 65))

        dl, dk, packs = mod.calculate_selected_pack_totals(["general", "field", "rescue"], pack_sizes)
        self.assertEqual((dl, dk, packs), (7, 18, ["field", "rescue"]))
        dl2, dk2, packs2 = mod.calculate_selected_pack_totals(["general", "rescue"], pack_sizes)
        self.assertEqual((dl2, dk2, packs2), (2, 7, ["rescue"]))
        self.assertEqual(mod.calculate_selected_pack_totals(["general"], pack_sizes), (0, 0, []))

        wizard_text = (TOOLS_DIR / "revenant-first-run").read_text(encoding="utf-8").lower()
        for stale in ("beta phase", "phase 3", "coming in"):
            self.assertNotIn(stale, wizard_text)
        sec_text = (TOOLS_DIR / "revenant-security").read_text(encoding="utf-8").lower()
        self.assertNotIn("(phase 3b)", sec_text)


if __name__ == "__main__":
    unittest.main()
