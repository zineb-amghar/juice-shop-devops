
import importlib.util
import json
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]
SCRIPT_PATH = PROJECT_DIR / "security-gate.py"

spec = importlib.util.spec_from_file_location("security_gate", SCRIPT_PATH)
security_gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(security_gate)


class SecurityGateTests(unittest.TestCase):

    def setUp(self):
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.test_dir = Path(self.temp_dir.name)

        self.baseline = {
            "baseline_version": 1,
            "status": "INITIAL_UNREVIEWED",
            "gitleaks": ["KNOWN-FINGERPRINT"],
            "semgrep": ["known-rule|known.py"],
            "npm_audit": ["100"],
            "npm_audit_severity": {"100": "high"}
        }

        self.gitleaks = [
            {"Fingerprint": "KNOWN-FINGERPRINT"}
        ]

        self.semgrep = {
            "results": [
                {
                    "check_id": "known-rule",
                    "path": "known.py"
                }
            ]
        }

        self.npm_audit = {
            "vulnerabilities": {
                "known-package": {
                    "via": [
                        {
                            "source": 100,
                            "severity": "high"
                        }
                    ]
                }
            }
        }

    def write_json(self, filename, data):
        path = self.test_dir / filename
        path.write_text(json.dumps(data), encoding="utf-8")
        return path

    def run_gate(self, gitleaks, semgrep, npm_audit):
        baseline_path = self.write_json("baseline.json", self.baseline)
        gitleaks_path = self.write_json("gitleaks.json", gitleaks)
        semgrep_path = self.write_json("semgrep.json", semgrep)
        npm_path = self.write_json("npm-audit.json", npm_audit)

        sys_argv = [
            "security-gate.py",
            "--gitleaks", str(gitleaks_path),
            "--semgrep", str(semgrep_path),
            "--npm-audit", str(npm_path),
            "--baseline", str(baseline_path)
        ]

        output = StringIO()

        old_argv = sys.argv
        try:
            sys.argv = sys_argv
            with redirect_stdout(output):
                result = security_gate.main()
        finally:
            sys.argv = old_argv

        return result, output.getvalue()

    def test_success_with_known_findings(self):
        result, output = self.run_gate(
            self.gitleaks,
            self.semgrep,
            self.npm_audit
        )

        self.assertEqual(result, 0)
        self.assertIn("Security Gate result: SUCCESS", output)

    def test_failure_with_new_gitleaks_fingerprint(self):
        gitleaks = self.gitleaks + [
            {"Fingerprint": "SYNTHETIC-NEW-FINGERPRINT"}
        ]

        result, output = self.run_gate(
            gitleaks,
            self.semgrep,
            self.npm_audit
        )

        self.assertEqual(result, 1)
        self.assertIn("new Gitleaks fingerprint", output)

    def test_failure_with_new_semgrep_finding(self):
        semgrep = {
            "results": self.semgrep["results"] + [
                {
                    "check_id": "new-rule",
                    "path": "new.py"
                }
            ]
        }

        result, output = self.run_gate(
            self.gitleaks,
            semgrep,
            self.npm_audit
        )

        self.assertEqual(result, 1)
        self.assertIn("new Semgrep finding", output)

    def test_failure_with_new_critical_advisory(self):
        npm_audit = {
            "vulnerabilities": {
                "known-package": {
                    "via": [
                        {
                            "source": 100,
                            "severity": "high"
                        },
                        {
                            "source": 200,
                            "severity": "critical"
                        }
                    ]
                }
            }
        }

        result, output = self.run_gate(
            self.gitleaks,
            self.semgrep,
            npm_audit
        )

        self.assertEqual(result, 1)
        self.assertIn("new High/Critical npm advisory", output)
        self.assertIn("Advisory ID: 200", output)

    def test_failure_prints_sorted_new_advisory_ids(self):
        npm_audit = {
            "vulnerabilities": {
                "known-package": {
                    "via": [
                        {"source": 100, "severity": "high"},
                        {"source": 205, "severity": "high"},
                        {"source": 201, "severity": "critical"}
                    ]
                }
            }
        }

        result, output = self.run_gate(
            self.gitleaks,
            self.semgrep,
            npm_audit
        )

        self.assertEqual(result, 1)
        self.assertIn("2 new High/Critical npm advisory(ies)", output)
        pos_201 = output.find("Advisory ID: 201")
        pos_205 = output.find("Advisory ID: 205")
        self.assertNotEqual(pos_201, -1)
        self.assertNotEqual(pos_205, -1)
        self.assertLess(pos_201, pos_205)

    def test_warning_with_new_moderate_advisory(self):
        npm_audit = {
            "vulnerabilities": {
                "known-package": {
                    "via": [
                        {
                            "source": 100,
                            "severity": "high"
                        },
                        {
                            "source": 300,
                            "severity": "moderate"
                        }
                    ]
                }
            }
        }

        result, output = self.run_gate(
            self.gitleaks,
            self.semgrep,
            npm_audit
        )

        self.assertEqual(result, 0)
        self.assertIn("WARNING:", output)
        self.assertIn("Security Gate result: SUCCESS", output)

    def test_windows_linux_path_compatibility(self):
        self.baseline["semgrep"] = [
            "known-rule|routes\\redirect.ts"
        ]

        semgrep = {
            "results": [
                {
                    "check_id": "known-rule",
                    "path": "routes/redirect.ts"
                }
            ]
        }

        result, output = self.run_gate(
            self.gitleaks,
            semgrep,
            self.npm_audit
        )

        self.assertEqual(result, 0)

    def test_failure_with_severity_escalation(self):
        self.npm_audit["vulnerabilities"]["known-package"]["via"][0][
            "severity"
        ] = "critical"

        result, output = self.run_gate(
            self.gitleaks,
            self.semgrep,
            self.npm_audit
        )

        self.assertEqual(result, 1)
        self.assertIn("npm severity escalation", output)

    def test_failure_with_invalid_report(self):
        result, output = self.run_gate(
            {"invalid": True},
            self.semgrep,
            self.npm_audit
        )

        self.assertEqual(result, 1)
        self.assertIn("FAILURE", output)

    def test_failure_with_missing_file(self):
        missing_file = self.test_dir / "missing.json"

        with self.assertRaises(ValueError):
            security_gate.load_json(missing_file)

    def test_failure_with_invalid_json(self):
        invalid_file = self.test_dir / "invalid.json"

        invalid_file.write_text(
            "{invalid json",
            encoding="utf-8"
        )

        with self.assertRaises(ValueError):
            security_gate.load_json(invalid_file)

    def test_failure_with_semgrep_errors(self):
        semgrep = {
            "results": [],
            "errors": [
                {"message": "Synthetic scan error"}
            ]
        }

        result, output = self.run_gate(
            self.gitleaks,
            semgrep,
            self.npm_audit
        )

        self.assertEqual(result, 1)
        self.assertIn("analysis errors", output)



if __name__ == "__main__":
    unittest.main(verbosity=2)
