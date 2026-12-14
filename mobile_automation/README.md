# EnzyXNova Appium mobile QA

This folder contains Android UI tests for the Flutter app.

## Files
- `requirements.txt`: Python test dependencies.
- `tests/conftest.py`: Appium driver fixture and failure screenshots.
- `tests/test_mobile_app.py`: five basic app launch, login, signup, and validation checks.

## Local run
1. Build the Flutter debug APK from the Flutter project root:
   `flutter build apk --debug`
2. Start an Android emulator and make sure it is visible in `adb devices`.
3. Install Appium 2 and the UiAutomator2 driver:
   `npm install --global appium`
   `appium driver install uiautomator2`
4. Start Appium in one PowerShell window:
   `appium --address 127.0.0.1 --port 4723`
5. In another PowerShell window, from the repository root:
   `py -3.11 -m pip install -r mobile_automation/requirements.txt`
   `py -3.11 -m pytest mobile_automation/tests -v`

The Android package is `com.example.enzyxnova` and the launch activity is
`com.example.enzyxnova.MainActivity`.

If your APK is in a different location, set `ENZYXNOVA_APK` to its full path
before running pytest. The tests are starter UI checks; selectors may need
adjustment if the app's visible wording or navigation changes.
