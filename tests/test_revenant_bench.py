#!/usr/bin/env python3
"""
Unit and Integration Tests for Revenant OS Electronics Bench Suite
Author: fixitdaztv
Date: 2026-12-19
"""

import importlib.util
from importlib.machinery import SourceFileLoader
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
BENCH_PATH = os.path.join(REPO_ROOT, "tools", "revenant-bench")
PARTS_DB_PATH = os.path.join(REPO_ROOT, "packs", "electronics", "parts_db.json")


def load_bench_module():
    loader = SourceFileLoader("revenant_bench", BENCH_PATH)
    spec = importlib.util.spec_from_loader("revenant_bench", loader)
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


def make_minimal_pdf(path, text=None):
    """Write a valid single-page PDF with or without a text layer for testing."""
    if text:
        escaped = text.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")
        stream = f"BT /F1 12 Tf 72 720 Td ({escaped}) Tj ET".encode("ascii")
        objs = [
            b"1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n",
            b"2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n",
            b"3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >> endobj\n",
            f"4 0 obj << /Length {len(stream)} >> stream\n".encode("ascii") + stream + b"\nendstream endobj\n",
            b"5 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj\n",
        ]
    else:
        stream = b""
        objs = [
            b"1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n",
            b"2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n",
            b"3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R >> endobj\n",
            b"4 0 obj << /Length 0 >> stream\n\nendstream endobj\n",
        ]

    out = bytearray(b"%PDF-1.4\n")
    offsets = []
    for obj in objs:
        offsets.append(len(out))
        out.extend(obj)
    xref_pos = len(out)
    out.extend(f"xref\n0 {len(objs) + 1}\n0000000000 65535 f \n".encode("ascii"))
    for off in offsets:
        out.extend(f"{off:010d} 00000 n \n".encode("ascii"))
    out.extend(f"trailer << /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{xref_pos}\n%%EOF\n".encode("ascii"))
    with open(path, "wb") as f:
        f.write(out)


class TestRevenantBench(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.bench = load_bench_module()
        cls.tmpdir = tempfile.mkdtemp(prefix="rev_bench_test_")

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmpdir, ignore_errors=True)

    def run_cli(self, *args, env_extra=None):
        env = os.environ.copy()
        env["REVENANT_PARTS_DB"] = PARTS_DB_PATH
        env["REVENANT_DATASHEETS_DB"] = os.path.join(self.tmpdir, "datasheets.db")
        env["REVENANT_NOTES_DIR"] = os.path.join(self.tmpdir, "notes")
        if env_extra:
            env.update(env_extra)
        return subprocess.run(
            [sys.executable, BENCH_PATH, *args],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            env=env,
        )

    def test_unit_parser(self):
        self.assertAlmostEqual(self.bench.parse_value("4k7"), 4700.0)
        self.assertAlmostEqual(self.bench.parse_value("0R47"), 0.47)
        self.assertAlmostEqual(self.bench.parse_value("10uF"), 10e-6)
        self.assertAlmostEqual(self.bench.parse_value("100n"), 100e-9)
        self.assertAlmostEqual(self.bench.parse_value("145M"), 145e6)

    def test_resistor_both_directions(self):
        dec = self.bench.calc_resistor(["yellow", "violet", "red", "gold"])
        self.assertIn("4.7 kohm +/-5%", dec)
        dec5 = self.bench.calc_resistor(["brown", "black", "black", "brown", "brown"])
        self.assertIn("1 kohm +/-1%", dec5)
        dec6 = self.bench.calc_resistor(["red", "red", "black", "brown", "brown", "brown"])
        self.assertIn("2.2 kohm +/-1% (100 ppm/K)", dec6)
        enc = self.bench.calc_resistor(["4k7"], bands=4)
        self.assertIn("yellow - violet - red", enc)

    def test_smd_and_eia96(self):
        self.assertIn("10 kohm", self.bench.calc_smd("103"))
        self.assertIn("47 kohm", self.bench.calc_smd("4702"))
        self.assertIn("4.7 ohm", self.bench.calc_smd("4R7"))
        self.assertIn("10 kohm (+/-1%)", self.bench.calc_smd("01C"))
        self.assertIn("49.9 ohm (+/-1%)", self.bench.calc_smd("68X"))

    def test_capacitor_expanded(self):
        c104 = self.bench.calc_cap(["104K"])
        self.assertIn("100 nF", c104)
        self.assertIn("0.1 uF", c104)
        self.assertIn("+/-10%", c104)
        c472 = self.bench.calc_cap(["472"])
        self.assertIn("4.7 nF", c472)
        c_volt = self.bench.calc_cap(["1H104K"])
        self.assertIn("50 V", c_volt)
        c_rev = self.bench.calc_cap(["100nF"], reverse=True)
        self.assertIn("104", c_rev)
        self.assertIn("discharge", c_rev.lower())

    def test_ohms_divider_led_series_parallel(self):
        ohm = self.bench.calc_ohms(v="12", r="470")
        self.assertIn("25.53 mA", ohm)
        div = self.bench.calc_divider("12", vout_raw="3.3")
        self.assertIn("R1=", div)
        led = self.bench.calc_led("12", "2.0", "15m", count=1)
        self.assertIn("680 ohm", led)
        sp = self.bench.calc_series_parallel("parallel", "r", ["10k", "10k"])
        self.assertIn("5 kohm", sp)

    def test_trace_db_freq_reactance_battery(self):
        tr = self.bench.calc_trace("2A")
        self.assertIn("IPC-2221", tr)
        db = self.bench.calc_db("power", "1", "100")
        self.assertIn("+20.000 dB", db)
        fr = self.bench.calc_freq("145M")
        self.assertIn("1/4-Wave", fr)
        rx = self.bench.calc_reactance(ind_raw="10u", cap_raw="100p")
        self.assertIn("5.033 MHz", rx)
        bat = self.bench.calc_battery("10Ah", "1A")
        self.assertIn("8.50 hours", bat)

    def test_invalid_inputs_no_traceback(self):
        for args in (
            ("ohms", "--v", "12"),
            ("smd", "BADCODE"),
            ("cap", "XYZ"),
            ("led", "--vs", "2", "--vf", "3", "--if", "10m"),
        ):
            res = self.run_cli(*args)
            self.assertNotEqual(res.returncode, 0)
            self.assertNotIn("Traceback", res.stderr)

    def test_database_validation(self):
        with open(PARTS_DB_PATH, "r", encoding="utf-8") as f:
            db = json.load(f)
        self.assertGreater(len(db["parts"]), 30)
        for p in db["parts"]:
            self.assertTrue(p.get("part"))
            self.assertTrue(p.get("function"))
            self.assertEqual(p.get("source"), "curated database")
            self.assertIsInstance(p.get("pinouts"), dict)
            self.assertGreater(len(p["pinouts"]), 0)

    def test_part_smdmark_and_pattern_decode(self):
        r_exact = self.run_cli("part", "LM358")
        self.assertEqual(r_exact.returncode, 0)
        self.assertIn("DIP-8", r_exact.stdout)
        self.assertIn("curated database", r_exact.stdout)

        r_pat = self.run_cli("part", "74HC999XYZ")
        self.assertEqual(r_pat.returncode, 0)
        self.assertIn("pattern decode", r_pat.stdout)
        self.assertIn("manufacturer-specific", r_pat.stdout)

        r_unk = self.run_cli("part", "ZZZNONEXISTENT999")
        self.assertEqual(r_unk.returncode, 0)
        self.assertIn("not found", r_unk.stdout.lower())

        r_smd = self.run_cli("smdmark", "1AM")
        self.assertEqual(r_smd.returncode, 0)
        self.assertIn("MMBT3904", r_smd.stdout)
        self.assertIn("WARNING", r_smd.stdout)

    def test_formulas_and_calculator_links(self):
        r_f = self.run_cli("formulas", "op-amp")
        self.assertEqual(r_f.returncode, 0)
        self.assertIn("Op-Amp", r_f.stdout)
        for entry in self.bench.FORMULAS:
            cmd_parts = entry["calc"].split()[1:]
            res = self.run_cli(*cmd_parts)
            self.assertEqual(res.returncode, 0, f"Formula calc failed: {entry['calc']} -> {res.stderr}")

    def test_datasheet_pdf_text_and_scanned(self):
        if not shutil.which("pdftotext"):
            self.skipTest("pdftotext not installed")
        text_pdf = os.path.join(self.tmpdir, "lm358_test.pdf")
        scan_pdf = os.path.join(self.tmpdir, "scanned_test.pdf")
        make_minimal_pdf(text_pdf, "LM358 Dual Operational Amplifier Absolute Maximum 32V")
        make_minimal_pdf(scan_pdf, text=None)

        r_add = self.run_cli("datasheet", "add", text_pdf, "--tag", "LM358-TEST")
        self.assertEqual(r_add.returncode, 0, r_add.stderr)
        r_search = self.run_cli("datasheet", "search", "Operational")
        self.assertEqual(r_search.returncode, 0)
        self.assertIn("lm358_test.pdf | page 1", r_search.stdout)

        r_scan = self.run_cli("datasheet", "add", scan_pdf)
        self.assertNotEqual(r_scan.returncode, 0)
        self.assertIn("scanned PDF", r_scan.stderr)

    def test_bench_notes_and_serial_usb(self):
        r_add = self.run_cli("note", "add", "Measured 5.02V on rail", "--tag", "bench1")
        self.assertEqual(r_add.returncode, 0)
        r_search = self.run_cli("note", "search", "5.02V")
        self.assertEqual(r_search.returncode, 0)
        out_md = os.path.join(self.tmpdir, "export.md")
        r_exp = self.run_cli("note", "export", "bench1", "--out", out_md)
        self.assertEqual(r_exp.returncode, 0)
        self.assertTrue(os.path.isfile(out_md))

        self.assertEqual(self.run_cli("serial", "list").returncode, 0)
        self.assertEqual(self.run_cli("usb", "list").returncode, 0)

    def test_shorthand_and_interactive_bench_mode(self):
        # Shorthand CLI tests
        self.assertIn("1 nF", self.run_cli("cap", "102").stdout)
        self.assertIn("100 nF", self.run_cli("cap", "104").stdout)
        self.assertIn("4.7 nF", self.run_cli("cap", "472").stdout)
        self.assertIn("104", self.run_cli("cap", "100n").stdout)
        self.assertIn("10 uF", self.run_cli("cap", "10u").stdout)
        self.assertIn("4.7 uF", self.run_cli("cap", "4.7uF").stdout)
        self.assertIn("600 ohm", self.run_cli("ohms", "12V", "20mA").stdout)
        self.assertIn("600 ohm", self.run_cli("ohms", "12", "V", "20", "mA").stdout)
        self.assertIn("6.0000 V", self.run_cli("divider", "12V", "10k", "10k").stdout)
        self.assertIn("150 ohm", self.run_cli("led", "5V", "2V", "20mA").stdout)
        for q in ("ne555", "NE555", "lm7805", "7805"):
            r = self.run_cli("part", q)
            self.assertEqual(r.returncode, 0)
            self.assertIn("curated database", r.stdout)

        # Extract embedded revenant-agent from rebuild_iso.sh and test interactive /bench mode
        agent_py = os.path.join(self.tmpdir, "revenant_agent_test.py")
        iso_sh = os.path.join(REPO_ROOT, "rebuild_iso.sh")
        lines = open(iso_sh, "r", encoding="utf-8").readlines()
        out, inside = [], False
        for l in lines:
            if "cat << 'AGENT_EOF' >" in l:
                inside = True
                continue
            if inside and l.strip() == "AGENT_EOF":
                break
            if inside:
                out.append(l)
        with open(agent_py, "w", encoding="utf-8") as f:
            f.writelines(out)

        # Put tools/revenant-bench on PATH as revenant-bench or use symlink in tmpdir
        bin_dir = os.path.join(self.tmpdir, "bin")
        os.makedirs(bin_dir, exist_ok=True)
        bench_link = os.path.join(bin_dir, "revenant-bench")
        if not os.path.exists(bench_link):
            os.symlink(BENCH_PATH, bench_link)

        env = os.environ.copy()
        env["PATH"] = bin_dir + os.pathsep + env.get("PATH", "")
        env["REVENANT_PARTS_DB"] = PARTS_DB_PATH
        env["REVENANT_DATASHEETS_DB"] = os.path.join(self.tmpdir, "datasheets.db")
        env["REVENANT_NOTES_DIR"] = os.path.join(self.tmpdir, "notes")

        script_input = "\n".join([
            "/bench",
            "cap 102",
            "ohms 12V 20mA",
            "part NE555",
            "smdmark A7",
            "formulas 555",
            "serial list",
            "/bench status",
            "notarealcmd",
            "exit",
            "exit",
        ]) + "\n"
        proc = subprocess.run(
            [sys.executable, agent_py],
            input=script_input,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            env=env,
            timeout=20,
        )
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertIn("bench>", proc.stdout)
        self.assertIn("1 nF", proc.stdout)
        self.assertIn("600 ohm", proc.stdout)
        self.assertIn("NE555", proc.stdout)
        self.assertIn("BAV99", proc.stdout)
        self.assertIn("Electronics Bench Status", proc.stdout)
        self.assertIn("Unknown bench command", proc.stdout)
        self.assertIn("Left bench mode", proc.stdout)
        self.assertIn("Exiting Revenant Agent", proc.stdout)


if __name__ == "__main__":
    unittest.main()
