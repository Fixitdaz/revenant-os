#!/usr/bin/env python3
"""
Unit and Integration Tests for Revenant OS Phase 3A
(Hardware Health, Security & Privacy, Model Manager, Bugalugs Handoff)
Author: fixitdaztv
Date: 2026-12-19
"""

import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
HEALTH_BIN = os.path.join(REPO_ROOT, "tools", "revenant-health")
SEC_BIN = os.path.join(REPO_ROOT, "tools", "revenant-security")
MOD_BIN = os.path.join(REPO_ROOT, "tools", "revenant-models")
HANDOFF_BIN = os.path.join(REPO_ROOT, "tools", "bugalugs-handoff-init")


class TestPhase3A(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmpdir = tempfile.mkdtemp(prefix="rev_p3a_test_")

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmpdir, ignore_errors=True)

    def test_health_cli_and_sanitised_export(self):
        r = subprocess.run([sys.executable, HEALTH_BIN, "--cli"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("10-Second Verdicts", r.stdout)

        san_path = os.path.join(self.tmpdir, "health_san.md")
        r_exp = subprocess.run([sys.executable, HEALTH_BIN, "--export", san_path], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(r_exp.returncode, 0, r_exp.stderr)
        txt = open(san_path, "r", encoding="utf-8").read()
        self.assertIn("10-Second Summary", txt)
        self.assertNotIn("127.0.0.1", txt)

        raw_path = os.path.join(self.tmpdir, "health_raw.md")
        r_raw = subprocess.run([sys.executable, HEALTH_BIN, "--export", raw_path, "--include-private"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(r_raw.returncode, 0, r_raw.stderr)
        self.assertTrue(os.path.isfile(raw_path))

    def test_security_status_leaves_and_wipe(self):
        r = subprocess.run([sys.executable, SEC_BIN, "--cli"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("Security & Privacy Status", r.stdout)
        self.assertIn("KeePassXC", r.stdout)

        r_l = subprocess.run([sys.executable, SEC_BIN, "leaves"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(r_l.returncode, 0, r_l.stderr)
        for expected in ("Bugalugs Online", "OmniRoute", "OTA Updates", "Pack Downloads", "Model Downloads", "Tailscale", "Ham Radio", "Mechanic", "Offline Map"):
            self.assertIn(expected, r_l.stdout)

        # Wipe protection: non-interactive / wrong name must NOT delete
        victim = os.path.join(self.tmpdir, "secret.txt")
        with open(victim, "w", encoding="utf-8") as f:
            f.write("top secret")
        r_w_bad = subprocess.run([sys.executable, SEC_BIN, "wipe", victim], input="wrong.txt\n", stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertNotEqual(r_w_bad.returncode, 0)
        self.assertTrue(os.path.isfile(victim))

    def test_model_manager_list_ram_use_checksum_and_delete(self):
        mdir = os.path.join(self.tmpdir, "models")
        os.makedirs(mdir, exist_ok=True)
        m15 = os.path.join(mdir, "qwen2.5-coder-1.5b-instruct-q4_k_m.gguf")
        with open(m15, "wb") as f:
            f.write(b"GGUF_DUMMY_15B")

        env = os.environ.copy()
        env["REVENANT_MODELS_DIR"] = mdir
        env["REVENANT_MODEL_PREF"] = os.path.join(self.tmpdir, "model_preference")
        env["REVENANT_BENCHMARKS_FILE"] = os.path.join(self.tmpdir, "bench.json")
        env["REVENANT_WIZARD_STATE"] = os.path.join(self.tmpdir, "wizard.json")

        r_list = subprocess.run([sys.executable, MOD_BIN, "list"], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(r_list.returncode, 0, r_list.stderr)
        self.assertIn("qwen2.5-coder-1.5b-instruct-q4_k_m.gguf", r_list.stdout)

        # Under 6 GB RAM: 'use 3b' without --force must refuse non-interactively
        env_4g = dict(env, REVENANT_SIMULATE_RAM_MB="4096")
        r_4g = subprocess.run([sys.executable, MOD_BIN, "use", "3b"], env=env_4g, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertNotEqual(r_4g.returncode, 0)
        self.assertIn("WARNING", r_4g.stdout)

        # >= 6 GB RAM: 'use 3b' succeeds and syncs wizard state
        env_8g = dict(env, REVENANT_SIMULATE_RAM_MB="8192")
        r_8g = subprocess.run([sys.executable, MOD_BIN, "use", "3b"], env=env_8g, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertEqual(r_8g.returncode, 0, r_8g.stderr)
        self.assertEqual(open(env["REVENANT_MODEL_PREF"]).read().strip(), "3b")
        self.assertEqual(json.load(open(env["REVENANT_WIZARD_STATE"]))["model_choice"], "3b")

        # Download checksum refusal using local file:// source
        src_dummy = os.path.join(self.tmpdir, "dummy_dl.gguf")
        with open(src_dummy, "wb") as f:
            f.write(b"BAD_PAYLOAD")
        r_dl_bad = subprocess.run(
            [sys.executable, MOD_BIN, "download", "3b", "--yes", "--source-url", f"file://{src_dummy}", "--sha256", "0" * 64],
            env=env_8g, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True
        )
        self.assertNotEqual(r_dl_bad.returncode, 0)
        self.assertIn("SHA-256 mismatch", r_dl_bad.stderr)

        # Benchmark when llama-server offline reports honestly
        env_off = dict(env, REVENANT_LLAMA_URL="http://127.0.0.1:59999/v1/chat/completions")
        r_bm = subprocess.run([sys.executable, MOD_BIN, "benchmark"], env=env_off, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertNotEqual(r_bm.returncode, 0)
        self.assertIn("Benchmark unavailable", r_bm.stdout)

        # Delete protection: refuses non-interactive delete and warns on only model
        r_del = subprocess.run([sys.executable, MOD_BIN, "delete", "qwen2.5-coder-1.5b-instruct-q4_k_m.gguf"], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.assertNotEqual(r_del.returncode, 0)
        self.assertIn("ONLY working local model", r_del.stdout)
        self.assertTrue(os.path.isfile(m15))

    def test_bugalugs_handoff_folders_idempotent(self):
        fake_home = os.path.join(self.tmpdir, "home_user")
        os.makedirs(os.path.join(fake_home, "Desktop"), exist_ok=True)
        for _ in range(2):
            r = subprocess.run(["bash", HANDOFF_BIN, fake_home], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            self.assertEqual(r.returncode, 0, r.stderr)
        self.assertTrue(os.path.isfile(os.path.join(fake_home, "Bugalugs-Outbox", "README.txt")))
        self.assertTrue(os.path.isfile(os.path.join(fake_home, "Bugalugs-Inbox", "README.txt")))
        self.assertTrue(os.path.isfile(os.path.join(fake_home, "Desktop", "Bugalugs_Outbox.desktop")))
        self.assertTrue(os.path.isfile(os.path.join(fake_home, "Desktop", "Bugalugs_Inbox.desktop")))
        readme_out = open(os.path.join(fake_home, "Bugalugs-Outbox", "README.txt"), "r", encoding="utf-8").read()
        self.assertIn("NOT sent anywhere automatically", readme_out)


if __name__ == "__main__":
    unittest.main()
