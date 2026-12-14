from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORT = ROOT / "mobile-reports" / "index.html"

def test_mobile_report_file_exists():
    assert REPORT.is_file() and REPORT.stat().st_size > 0

def test_mobile_report_has_correct_heading():
    html = REPORT.read_text(encoding="utf-8")
    assert "Mobile Automation Reports" in html

def test_mobile_report_identifies_appium_and_android():
    html = REPORT.read_text(encoding="utf-8")
    assert "Appium" in html
    assert "Android" in html

def test_mobile_report_shows_pending_execution_status():
    html = REPORT.read_text(encoding="utf-8")
    assert "Awaiting execution data" in html

def test_mobile_report_has_project_navigation():
    html = REPORT.read_text(encoding="utf-8")
    assert "github.com/srishamsimats-bit/enzyxnova-backend" in html
    assert "href=" in html