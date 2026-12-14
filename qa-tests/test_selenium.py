import os
import pytest
from selenium import webdriver
from selenium.webdriver.chrome.options import Options

URL = os.environ.get("ENZYXNOVA_TEST_URL", "http://127.0.0.1:8080/")

@pytest.fixture(scope="module")
def browser():
    options = Options()
    options.add_argument("--headless")
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--window-size=1440,1000")
    options.set_capability("goog:loggingPrefs", {"browser": "ALL"})
    driver = webdriver.Chrome(options=options)
    driver.get(URL)
    yield driver
    driver.quit()

def test_web_page_loads(browser):
    assert browser.current_url.startswith("http")

def test_page_title_is_present(browser):
    assert browser.title.strip()

def test_page_body_is_present(browser):
    assert browser.find_element("tag name", "body")

def test_flutter_bootstrap_is_included(browser):
    scripts = browser.find_elements("css selector", 'script[src*="flutter_bootstrap.js"]')
    assert scripts, "Flutter bootstrap script was not found."

def test_browser_has_no_severe_console_errors(browser):
    severe = [
        entry for entry in browser.get_log("browser")
        if entry.get("level") == "SEVERE"
    ]
    assert not severe, f"Severe browser console errors: {severe}"
