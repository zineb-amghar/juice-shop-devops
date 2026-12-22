
import argparse
import json
import sys
from pathlib import Path


SEVERITY_RANK = {
    "info": 0,
    "low": 1,
    "moderate": 2,
    "high": 3,
    "critical": 4,
}


def normalize_path(value):
    return value.replace("\\", "/")


def load_json(path):
    file_path = Path(path)

    try:
        raw = file_path.read_bytes()
    except OSError as error:
        raise ValueError(f"Cannot read file: {path}") from error

    try:
        content = raw.decode("utf-8-sig")
    except UnicodeDecodeError:
        try:
            content = raw.decode("utf-16")
        except UnicodeDecodeError as error:
            raise ValueError(
                f"Unsupported encoding: {path}"
            ) from error

    try:
        return json.loads(content)
    except json.JSONDecodeError as error:
        raise ValueError(
            f"Cannot read valid JSON: {path}"
        ) from error


def validate_baseline(data):
    required = [
        "gitleaks",
        "semgrep",
        "npm_audit",
        "npm_audit_severity",
    ]

    if not isinstance(data, dict):
        raise ValueError("Baseline must be a JSON object.")

    for key in required:
        if key not in data:
            raise ValueError(f"Baseline is missing: {key}")

    for key in required[:3]:
        if not isinstance(data[key], list):
            raise ValueError(
                f"Baseline field '{key}' must be a list."
            )

        if not all(
            isinstance(item, str) and item.strip()
            for item in data[key]
        ):
            raise ValueError(
                f"Baseline field '{key}' must contain non-empty strings."
            )

    if not isinstance(data["npm_audit_severity"], dict):
        raise ValueError(
            "npm_audit_severity must be an object."
        )

    for advisory_id in data["npm_audit"]:
        severity = data["npm_audit_severity"].get(advisory_id)

        if (
            not isinstance(severity, str)
            or severity not in SEVERITY_RANK
        ):
            raise ValueError(
                f"Missing or invalid baseline severity "
                f"for advisory {advisory_id}."
            )

    return data


def analyze_gitleaks(report, baseline):
    if not isinstance(report, list):
        raise ValueError(
            "Gitleaks report must be a JSON array."
        )

    fingerprints = set()

    for finding in report:
        if not isinstance(finding, dict):
            raise ValueError("Invalid Gitleaks finding.")

        fingerprint = finding.get("Fingerprint")

        if (
            not isinstance(fingerprint, str)
            or not fingerprint.strip()
        ):
            raise ValueError(
                "Gitleaks finding without fingerprint."
            )

        fingerprints.add(normalize_path(fingerprint))

    normalized_baseline = {
        normalize_path(item)
        for item in baseline["gitleaks"]
    }

    new_findings = fingerprints - normalized_baseline

    return len(fingerprints), new_findings


def analyze_semgrep(report, baseline):
    if (
        not isinstance(report, dict)
        or not isinstance(report.get("results"), list)
    ):
        raise ValueError(
            "Invalid Semgrep report structure."
        )

    if report.get("errors"):
        raise ValueError(
            "Semgrep report contains analysis errors."
        )

    findings = set()

    for finding in report["results"]:
        if not isinstance(finding, dict):
            raise ValueError("Invalid Semgrep finding.")

        check_id = finding.get("check_id")
        path = finding.get("path")

        if (
            not isinstance(check_id, str)
            or not check_id.strip()
            or not isinstance(path, str)
            or not path.strip()
        ):
            raise ValueError(
                "Semgrep finding missing check_id or path."
            )

        normalized_path = normalize_path(path)

        findings.add(f"{check_id}|{normalized_path}")

    normalized_baseline = {
        normalize_path(item)
        for item in baseline["semgrep"]
    }

    new_findings = findings - normalized_baseline

    return len(findings), new_findings


def analyze_npm_audit(report, baseline):
    if not isinstance(report, dict):
        raise ValueError(
            "npm audit report must be a JSON object."
        )

    if report.get("error"):
        raise ValueError(
            "npm audit report contains an execution error."
        )

    vulnerabilities = report.get("vulnerabilities")

    if not isinstance(vulnerabilities, dict):
        raise ValueError(
            "Invalid npm audit vulnerabilities section."
        )

    current = {}

    for package in vulnerabilities.values():
        if not isinstance(package, dict):
            raise ValueError(
                "Invalid npm audit package entry."
            )

        via = package.get("via")

        if not isinstance(via, list):
            raise ValueError(
                "Invalid npm audit via field."
            )

        for advisory in via:

            # npm audit can reference another vulnerable package.
            if isinstance(advisory, str):
                continue

            if not isinstance(advisory, dict):
                raise ValueError(
                    "Invalid npm audit advisory structure."
                )

            source = advisory.get("source")
            severity = advisory.get("severity")

            if (
                not isinstance(source, (str, int))
                or isinstance(source, bool)
                or not str(source).strip()
                or not isinstance(severity, str)
                or severity not in SEVERITY_RANK
            ):
                raise ValueError(
                    "Invalid npm audit advisory."
                )

            source = str(source)
            old = current.get(source)

            if (
                old is None
                or SEVERITY_RANK[severity] > SEVERITY_RANK[old]
            ):
                current[source] = severity

    baseline_ids = set(baseline["npm_audit"])
    baseline_severity = baseline["npm_audit_severity"]

    new_critical_high = set()
    new_moderate_low = set()
    escalations = set()

    for advisory_id, severity in current.items():

        if advisory_id not in baseline_ids:

            if (
                SEVERITY_RANK[severity]
                >= SEVERITY_RANK["high"]
            ):
                new_critical_high.add(advisory_id)
            else:
                new_moderate_low.add(advisory_id)

            continue

        old_severity = baseline_severity.get(advisory_id)

        if (
            not isinstance(old_severity, str)
            or old_severity not in SEVERITY_RANK
        ):
            raise ValueError(
                f"Missing or invalid baseline severity "
                f"for advisory {advisory_id}."
            )

        if (
            SEVERITY_RANK[severity]
            > SEVERITY_RANK[old_severity]
        ):
            escalations.add(advisory_id)

    return (
        len(current),
        new_critical_high,
        new_moderate_low,
        escalations,
    )


def main():
    parser = argparse.ArgumentParser(
        description="DevSecOps Security Gate"
    )

    parser.add_argument("--gitleaks", required=True)
    parser.add_argument("--semgrep", required=True)
    parser.add_argument("--npm-audit", required=True)
    parser.add_argument("--baseline", required=True)

    args = parser.parse_args()

    try:
        baseline = validate_baseline(
            load_json(args.baseline)
        )

        gitleaks = load_json(args.gitleaks)
        semgrep = load_json(args.semgrep)
        npm_audit = load_json(args.npm_audit)

        g_count, g_new = analyze_gitleaks(
            gitleaks, baseline
        )

        s_count, s_new = analyze_semgrep(
            semgrep, baseline
        )

        (
            n_count,
            n_new_high,
            n_new_low,
            n_escalations,
        ) = analyze_npm_audit(npm_audit, baseline)

    except (ValueError, OSError) as error:
        print(f"FAILURE: {error}")
        print("Security Gate result: FAILURE")
        return 1

    failures = []

    print("\n========== SECURITY GATE ==========")

    print(f"Gitleaks unique findings: {g_count}")
    print(f"Semgrep findings: {s_count}")
    print(f"npm audit advisories: {n_count}")

    if g_new:
        failures.append(
            f"{len(g_new)} new Gitleaks fingerprint(s)"
        )

    if s_new:
        failures.append(
            f"{len(s_new)} new Semgrep finding(s)"
        )

    if n_new_high:
        failures.append(
            f"{len(n_new_high)} new High/Critical npm advisory(ies)"
        )

        for advisory_id in sorted(n_new_high):
            failures.append(
                f"  Advisory ID: {advisory_id}"
            )

    if n_escalations:
        failures.append(
            f"{len(n_escalations)} npm severity escalation(s)"
        )

    if n_new_low:
        print(
            f"WARNING: {len(n_new_low)} "
            "new Low/Moderate npm advisory(ies)"
        )

    if baseline.get("status") == "INITIAL_UNREVIEWED":
        print(
            "WARNING: Baseline is INITIAL_UNREVIEWED; "
            "findings are not approved."
        )

    if failures:
        print("\nFAILURE:")

        for failure in failures:
            print(f"- {failure}")

        print("Security Gate result: FAILURE")
        return 1

    print("\nSecurity Gate result: SUCCESS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
