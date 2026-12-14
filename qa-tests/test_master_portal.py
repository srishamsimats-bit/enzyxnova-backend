from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PORTAL = ROOT / "qa-portal" / "index.html"

def test_master_portal_file_exists():
    assert PORTAL.is_file() and PORTAL.stat().st_size > 0

def test_master_portal_has_correct_title():
    html = PORTAL.read_text(encoding="utf-8")
    assert "EnzyXNova" in html
    assert "Master QA" in html

def test_all_six_workflow_names_are_present():
    html = PORTAL.read_text(encoding="utf-8")
    names = [
        "Appium QA",
        "Deploy Master QA and Security Portal to GitHub Pages",
        "Deploy Mobile Automation Reports to GitHub Pages",
        "K6 Load QA",
        "Passive Security QA",
        "Selenium QA",
    ]
    for name in names:
        assert name in html, f"Missing workflow: {name}"

def test_project_navigation_links_exist():
    html = PORTAL.read_text(encoding="utf-8")
    assert "github.com/srishamsimats-bit/enzyxnova-backend" in html
    assert "enzyxnova-backend.onrender.com" in html

def test_portal_discloses_placeholder_statuses():
    html = PORTAL.read_text(encoding="utf-8").lower()
    assert "placeholder" in html or "awaiting" in html
