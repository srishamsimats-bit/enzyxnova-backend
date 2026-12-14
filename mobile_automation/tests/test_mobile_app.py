from appium.webdriver.common.appiumby import AppiumBy


def visible_texts(driver, text):
    elements = driver.find_elements(
        AppiumBy.ANDROID_UIAUTOMATOR,
        f'new UiSelector().textContains("{text}")',
    )
    return [element for element in elements if element.is_displayed()]


def test_app_launches(driver):
    assert driver.current_package == "com.example.enzyxnova"


def test_login_screen_is_available(driver):
    assert (
        visible_texts(driver, "Log in")
        and visible_texts(driver, "Welcome back")
        and visible_texts(driver, "Email")
    ), "Expected login screen content was not visible."


def test_signup_screen_can_be_opened(driver):
    create_account = visible_texts(driver, "Create one")
    assert create_account, "Could not find the Create one navigation button."
    create_account[-1].click()

    assert (
        visible_texts(driver, "Set up your workspace")
        and visible_texts(driver, "Full name")
        and visible_texts(driver, "Create account")
    ), "Signup screen did not show its expected content."


def test_login_rejects_empty_form(driver):
    login_buttons = visible_texts(driver, "Log in")
    assert login_buttons, "Could not find a visible Log in button."
    login_buttons[-1].click()

    assert (
        visible_texts(driver, "Enter your email address")
        and visible_texts(driver, "Enter your password")
    ), "Expected empty-form validation messages were not visible."


def test_login_form_has_email_and_password_fields(driver):
    assert visible_texts(driver, "Email"), "Email field/label was not found."
    assert visible_texts(driver, "Password"), "Password field/label was not found."
