from pathlib import Path
import json
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def test_python_dependencies_have_no_known_audit_findings():
    result = subprocess.run(
        ["pip-audit", "-r", str(ROOT / "requirements.txt")],
        capture_output=True, text=True
    )
    assert result.returncode == 0, result.stdout + result.stderr


def test_backend_has_only_reviewed_bandit_findings():
    backend = ROOT / "enzyxnova_app.py"
    source = backend.read_text(encoding="utf-8")

    result = subprocess.run(
        ["bandit", "-q", "-f", "json", "-ll", str(backend)],
        capture_output=True, text=True
    )

    assert result.returncode in (0, 1), (
        "Bandit could not complete successfully:\n"
        + result.stdout + result.stderr
    )

    report = json.loads(result.stdout)
    findings = report.get("results", [])

    unexpected = []

    for finding in findings:
        test_id = finding.get("test_id")

        if test_id == "B310":
            fixed_https_endpoint = (
                "'https://api.groq.com/openai/v1/chat/completions'" in source
                and "urlopen(provider_request, timeout=60)" in source
            )
            if not fixed_https_endpoint:
                unexpected.append(finding)

        elif test_id == "B104":
            intentional_render_binding = (
                "app.run(host='0.0.0.0', port=port, debug=False)" in source
            )
            if not intentional_render_binding:
                unexpected.append(finding)

        else:
            unexpected.append(finding)

    assert not unexpected, (
        "Unreviewed medium/high Bandit findings:\n"
        + json.dumps(unexpected, indent=2)
    )


def test_no_secret_bearing_files_are_committed():
    forbidden = {".env", ".pem", ".key"}
    matches = [
        path for path in ROOT.rglob("*")
        if path.is_file()
        and path.suffix.lower() in forbidden
        and ".git" not in path.parts
    ]
    assert not matches, f"Potential secret files: {matches}"


def test_backend_has_no_obvious_hardcoded_api_secret():
    source = (ROOT / "enzyxnova_app.py").read_text(encoding="utf-8")
    pattern = r"""(?i)(api_key|secret_key|password)\s*=\s*["'][A-Za-z0-9_/-]{16,}["']"""
    assert not re.search(pattern, source), "Possible hardcoded secret assignment found."


def test_backend_debug_mode_is_disabled():
    source = (ROOT / "enzyxnova_app.py").read_text(encoding="utf-8")
    assert "app.run(host='0.0.0.0', port=port, debug=False)" in source
