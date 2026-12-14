# EnzyXNova local Android installation (Windows)

This workflow builds a **debug APK**, serves it over your local Wi-Fi, and
generates a QR code that points directly to that APK. Keep the laptop and phone
on the same trusted Wi-Fi network. This is a development setup, not a
production deployment.

## Prerequisites

- Windows PowerShell 5.1 or newer.
- Flutter SDK and Android SDK configured; `flutter doctor` should report the
  Android toolchain as ready. The project already records `flutter.sdk` in
  `android\local.properties`; Flutter must also be on `PATH` or that path must
  exist.
- Python 3.10 or newer. Prefer the Python launcher (`py -3`) if installed.
- Backend Python packages, including the QR image dependency.
- A Groq API key configured in the **backend process environment** to run
  provider-backed analysis. Never add the key to Flutter source, a Dart define,
  an APK, a QR code, or a command checked into source control.

Open the Flutter project root (the folder containing `pubspec.yaml`) in VS
Code. The Flask app (`enzyxnova_app.py`) and its requirements file are in the project root.

### Install Python dependencies

In PowerShell, from the project root:

```powershell
py -3 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r ".\requirements.txt"
```

If `py -3` is unavailable, install Python 3.10+ and use its full
`python.exe` path to create the virtual environment. The workflow checks the
selected Python environment and prints the missing modules and install
command if dependencies are not installed.

The projectâ€™s local SQLite database is
`instance\enzyxnova-dev.sqlite3`.
The workflow starts the existing Flask application with `DATABASE_URL`
removed from that child process, so it selects this local database instead
of accidentally using a separately configured remote database. Existing
SQLite data is retained.

## Start the backend, build the APK, and host it

From the VS Code terminal opened at the Flutter project root:

```powershell
.\run_enzyxnova.ps1
```

If PowerShell blocks local scripts, for the current terminal only run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\run_enzyxnova.ps1
```

The script detects an active Wi-Fi IPv4 address, starts the Flask app on
`0.0.0.0:5000` (or verifies the existing EnzyXNova health endpoint on that
port), and builds a fresh debug APK with
`API_BASE_URL=http://<detected-wifi-ip>:5000`. It then copies the APK and
generates a QR image under `distribution\public\`, starts the download server
on port 8765, and checks both the backend health URL and the direct APK URL
before reporting success.

The terminal shows the actual download URL and QR image path. Open the PNG
`distribution\public\enzyxnova-debug-qr.png` on the laptop or another screen
for scanning; the APK is
`distribution\public\enzyxnova-debug.apk`.

To select another unused download port:

```powershell
.\run_enzyxnova.ps1 -DownloadPort 8766
```

The download URL and QR code are local-network resources, not internet links.
They work only while the laptopâ€™s backend and download server are running and
the phone can reach the laptop over the same Wi-Fi network.

## Scan and install on Android

1. Connect the phone to the same Wi-Fi network as the laptop.
2. Scan the displayed QR image, or open the shown APK URL in the phone browser.
3. Download `enzyxnova-debug.apk`.
4. Open the downloaded APK. If asked, allow the browser or file manager to
   install unknown apps, then confirm **Install**.
5. Launch EnzyXNova. Its backend URL points to the laptopâ€™s detected Wi-Fi IP.

To update an existing installation, keep the same app ID and debug signing
identity and install a newer APK over the existing app. Android may ask you to
confirm the update. If it reports a signature conflict, the installed app was
signed with a different key; uninstalling it removes its local app data.

## Stop the workflow

In another terminal at the project root, run:

```powershell
.\stop_enzyxnova.ps1
```

The stop script checks recorded process IDs and command-line markers, and stops
only the backend and download server started by this workflow. If port 5000
was already serving the EnzyXNova health endpoint, it is treated as an
externally started backend and is left running. The generated APK and QR
image are retained.

## Windows Firewall

If the phone cannot load the URL, allow the Python executable selected by the
script through **Windows Defender Firewall â†’ Allow an app through firewall**,
checking **Private** networks only. Alternatively, in an elevated PowerShell,
create scoped inbound rules for the local subnet:

```powershell
New-NetFirewallRule -DisplayName "EnzyXNova local backend" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 5000 -Profile Private -RemoteAddress LocalSubnet
New-NetFirewallRule -DisplayName "EnzyXNova APK download" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 8765 -Profile Private -RemoteAddress LocalSubnet
```

If you started the workflow with a different `-DownloadPort`, use that port in
the second rule. Remove rules later from Windows Firewall or with
`Remove-NetFirewallRule -DisplayName "EnzyXNova local backend"` and
`Remove-NetFirewallRule -DisplayName "EnzyXNova APK download"`.

## Troubleshooting

- **No Wi-Fi address:** connect the laptop to Wi-Fi and retry. The workflow
  deliberately does not substitute localhost or an old saved IP.
- **Port 5000 is occupied:** the script reuses it only if the EnzyXNova health
  endpoint responds correctly. Otherwise stop the conflicting service or free
  port 5000.
- **Download port is occupied:** rerun with a different unused
  `-DownloadPort`; update the firewall rule if needed.
- **Python/module error:** activate the project virtual environment and
  install the backend `requirements.txt`. Use Python 3.10+; Python 2 is not
  supported.
- **Flutter/Gradle build error:** run `flutter doctor`, confirm Android SDK
  licenses/toolchain setup, and retry. The script does not create a release
  build or change signing configuration.
- **Android says it cannot connect:** confirm the phone and laptop are on the
  same Wi-Fi, use the displayed IP (not localhost), and check Private-network
  firewall access to ports 5000 and 8765.
- **Backend health works but analysis fails:** provider-backed analysis needs
  `GROQ_API_KEY` set in the backend process environment. A missing key returns
  a clear service-unavailable error; no mock result is substituted.
- **Previously embedded key:** older source archives or APKs may still
  contain the old credential. Treat it as exposed and rotate it; do not
  redistribute those old artifacts.

The workflow confirms connectivity from the laptop. It cannot verify that a
particular Android phone has scanned, downloaded, or installed the APK.
