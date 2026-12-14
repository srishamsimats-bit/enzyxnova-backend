# EnzyXNova

AI-powered enzyme intelligence platform combining a Flutter application with a Python Flask backend.

## Project Structure

- lib/ - Flutter application source code.
- android/ - Android application configuration.
- enzyxnova_app.py - Flask backend entry point.
- requirements.txt - Python backend dependencies.
- test/ - Flutter tests.
- .github/workflows/ - GitHub Actions CI workflows.

## Technologies

- Flutter and Dart
- Python and Flask
- SQLAlchemy
- SQLite for local development
- MySQL-compatible database support
- GitHub Actions

## Local Development

### Backend

Install Python 3.10 or later.

Create a virtual environment:

    python -m venv .venv
    .\.venv\Scripts\Activate.ps1

Install dependencies:

    python -m pip install --upgrade pip
    pip install -r requirements.txt

Configure required environment variables privately before running the backend.

Start the backend:

    python enzyxnova_app.py

### Flutter

Install Flutter and configure the Android SDK.

Get dependencies:

    flutter pub get

Analyze the application:

    flutter analyze --no-fatal-infos

Run tests:

    flutter test

## GitHub Actions

Automated workflows check Flutter code and tests, and install Python dependencies and check backend syntax.

Workflows run on pushes and pull requests targeting main.

## Database

SQLite is configured for local development when DATABASE_URL is not supplied. Production requires a persistent database.

## Security

- Never commit .env files, API keys, passwords, database credentials, or signing keys.
- Store production secrets in deployment environment settings.
- Never expose private credentials in source code or workflow logs.

## Deployment

Production backend hosting is planned separately. Verify deployment configuration and database persistence before production use.
