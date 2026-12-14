import os
from pathlib import Path

import pytest
from appium import webdriver
from appium.options.android import UiAutomator2Options


PROJECT_ROOT = Path(__file__).resolve().parents[2]
APK_PATH = Path(
    os.environ.get(
        "ENZYXNOVA_APK",
        PROJECT_ROOT / "build" / "app" / "outputs" / "flutter-apk" / "app-debug.apk",
    )
)


@pytest.fixture
def driver():
    if not APK_PATH.is_file():
        pytest.fail(f"Android APK was not found: {APK_PATH}")

    options = UiAutomator2Options()
    options.platform_name = "Android"
    options.automation_name = "UiAutomator2"
    options.device_name = os.environ.get("ANDROID_DEVICE_NAME", "Android Emulator")
    options.app_package = "com.example.enzyxnova"
    options.app_activity = "com.example.enzyxnova.MainActivity"
    options.no_reset = False
    options.auto_grant_permissions = True
    options.app = str(APK_PATH.resolve())

    server_url = os.environ.get(
        "APPIUM_SERVER_URL",
        "http://127.0.0.1:4723",
    )

    session = webdriver.Remote(server_url, options=options)
    session.implicitly_wait(5)

    try:
        yield session
    finally:
        session.quit()


@pytest.fixture(autouse=True)
def screenshot_on_failure(request, driver):
    yield

    report = getattr(request.node, "rep_call", None)
    if report is not None and report.failed:
        screenshot_dir = PROJECT_ROOT / "mobile_automation" / "screenshots"
        screenshot_dir.mkdir(parents=True, exist_ok=True)

        safe_name = "".join(
            character if character.isalnum() or character in "-_" else "_"
            for character in request.node.name
        )

        driver.save_screenshot(str(screenshot_dir / f"{safe_name}.png"))


@pytest.hookimpl(hookwrapper=True)
def pytest_runtest_makereport(item, call):
    outcome = yield
    report = outcome.get_result()
    setattr(item, f"rep_{report.when}", report)
