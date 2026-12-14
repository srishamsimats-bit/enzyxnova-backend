param(
    [ValidateRange(1, 65535)]
    [int]$DownloadPort = 8765
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = $PSScriptRoot
$BackendRoot = $ProjectRoot
$BackendEntry = Join-Path $BackendRoot 'enzyxnova_app.py'
$BackendRequirements = Join-Path $BackendRoot 'requirements.txt'

if (-not (Test-Path -LiteralPath (Join-Path $ProjectRoot 'pubspec.yaml'))) {
    throw "Flutter project root not found beside this script: $ProjectRoot"
}

if (-not (Test-Path -LiteralPath $BackendEntry) -or
    -not (Test-Path -LiteralPath $BackendRequirements)) {
    throw "The Flask entry point or requirements.txt is missing in '$BackendRoot'."
}

$DebugManifest = Join-Path $ProjectRoot 'android\app\src\debug\AndroidManifest.xml'
if (-not (Test-Path -LiteralPath $DebugManifest)) {
    throw 'Android debug manifest is missing. Add INTERNET permission and debug-only usesCleartextTraffic="true" before using a local HTTP backend.'
}
$ManifestText = Get-Content -LiteralPath $DebugManifest -Raw
if ($ManifestText -notmatch 'android\.permission\.INTERNET' -or
    $ManifestText -notmatch 'android:usesCleartextTraffic\s*=\s*"true"') {
    throw 'Android debug network configuration is incomplete. INTERNET permission and debug-only cleartext traffic are required for the local HTTP backend.'
}

function Get-ActiveWifiIPv4 {
    $candidates = @(
        foreach ($adapter in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
            if ($adapter.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up -or
                $adapter.NetworkInterfaceType -ne [System.Net.NetworkInformation.NetworkInterfaceType]::Wireless80211) {
                continue
            }
            $properties = $adapter.GetIPProperties()
            $hasGateway = @($properties.GatewayAddresses | Where-Object {
                $_.Address.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork -and
                $_.Address.ToString() -ne '0.0.0.0'
            }).Count -gt 0
            if (-not $hasGateway) { continue }
            foreach ($address in $properties.UnicastAddresses) {
                if ($address.Address.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork -and
                    -not [System.Net.IPAddress]::IsLoopback($address.Address) -and
                    $address.Address.ToString() -notlike '169.254.*') {
                    [pscustomobject]@{
                        Interface = $adapter.Name
                        Address = $address.Address.ToString()
                    }
                }
            }
        }
    )
    if ($candidates.Count -eq 0) {
        throw 'No active Wi-Fi IPv4 address with a gateway was found. Connect this laptop to Wi-Fi and try again.'
    }
    if ($candidates.Count -gt 1) {
        Write-Warning ("Several active Wi-Fi addresses were found; using {0} on {1}." -f $candidates[0].Address, $candidates[0].Interface)
    }
    return $candidates[0].Address
}

function Test-TcpPort {
    param([string]$Address, [int]$Port)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $pending = $client.BeginConnect($Address, $Port, $null, $null)
        if (-not $pending.AsyncWaitHandle.WaitOne(900)) { return $false }
        $client.EndConnect($pending)
        return $client.Connected
    }
    catch {
        return $false
    }
    finally {
        $client.Dispose()
    }
}

function Get-LocalHttpResponse {
    param([string]$Url, [string]$Method = 'GET')
    $request = [System.Net.HttpWebRequest]::Create($Url)
    $request.Proxy = $null
    $request.Timeout = 2500
    $request.ReadWriteTimeout = 2500
    $request.Method = $Method
    $response = $request.GetResponse()
    try {
        $reader = New-Object System.IO.StreamReader($response.GetResponseStream())
        try {
            return [pscustomobject]@{
                StatusCode = [int]$response.StatusCode
                Body = $reader.ReadToEnd()
                ContentLength = [long]$response.ContentLength
            }
        }
        finally {
            $reader.Dispose()
        }
    }
    finally {
        $response.Dispose()
    }
}

function Stop-StartedProcess {
    param([string]$ExpectedMarker, [string]$ExpectedExtraMarker)
    if (-not $ExpectedMarker) { return }
    $processes = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
        $_.CommandLine -and
        $_.CommandLine.IndexOf($ExpectedMarker, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and
        (-not $ExpectedExtraMarker -or
            $_.CommandLine.IndexOf($ExpectedExtraMarker, [StringComparison]::OrdinalIgnoreCase) -ge 0)
    })
    foreach ($process in $processes) {
        Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
    }
}

$DistributionRoot = Join-Path $ProjectRoot 'distribution'
$PublicRoot = Join-Path $DistributionRoot 'public'
$RuntimeRoot = Join-Path $DistributionRoot 'runtime'
$StatePath = Join-Path $RuntimeRoot 'run_state.json'
$RunId = [guid]::NewGuid().ToString('N')
$BackendRunner = Join-Path $RuntimeRoot "backend_runner_$RunId.py"
$DownloadServerRunner = Join-Path $RuntimeRoot "download_server_$RunId.py"
$QrGenerator = Join-Path $RuntimeRoot 'qr_generator.py'
$BackendStdout = Join-Path $RuntimeRoot 'backend.stdout.log'
$BackendStderr = Join-Path $RuntimeRoot 'backend.stderr.log'
$ServerStdout = Join-Path $RuntimeRoot 'download-server.stdout.log'
$ServerStderr = Join-Path $RuntimeRoot 'download-server.stderr.log'
$DependencyCheckPath = Join-Path $RuntimeRoot 'check_dependencies.py'
$ApkPath = Join-Path $PublicRoot 'enzyxnova-debug.apk'
$QrPath = Join-Path $PublicRoot 'enzyxnova-debug-qr.png'
$BackendPid = 0
$ServerPid = 0
$BackendStartedHere = $false
$ServerStartedHere = $false
$BackendMarker = $BackendRunner
$ServerMarker = $DownloadServerRunner
$ServerExtraMarker = $null

try {
    if (Test-Path -LiteralPath $StatePath) {
        $oldState = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
        $runningBackend = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
            $_.CommandLine -and $_.CommandLine.IndexOf([string]$oldState.BackendMarker, [StringComparison]::OrdinalIgnoreCase) -ge 0
        })
        $runningServer = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
            $_.CommandLine -and
            $_.CommandLine.IndexOf([string]$oldState.DownloadServerMarker, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and
            (-not $oldState.DownloadServerExtraMarker -or
                $_.CommandLine.IndexOf([string]$oldState.DownloadServerExtraMarker, [StringComparison]::OrdinalIgnoreCase) -ge 0)
        })
        if ($runningBackend.Count -gt 0 -or $runningServer.Count -gt 0) {
            throw 'A previous EnzyXNova workflow process is still running. Run stop_enzyxnova.ps1 first.'
        }
        Remove-Item -LiteralPath $StatePath -Force
    }

    $WifiIp = Get-ActiveWifiIPv4
    $BackendUrl = "http://${WifiIp}:5000"
    $DownloadUrl = "http://${WifiIp}:${DownloadPort}/enzyxnova-debug.apk"
    New-Item -ItemType Directory -Force -Path $PublicRoot, $RuntimeRoot | Out-Null

    if ((Test-TcpPort -Address '127.0.0.1' -Port $DownloadPort) -or
        (Test-TcpPort -Address $WifiIp -Port $DownloadPort)) {
        throw "Download port $DownloadPort is already occupied. Stop its owner or rerun with -DownloadPort and an unused port."
    }

    $PythonExe = $null
    $PythonCandidates = @(
        (Join-Path $BackendRoot '.venv\Scripts\python.exe'),
        (Join-Path $ProjectRoot '.venv\Scripts\python.exe')
    )
    foreach ($candidateName in @('py', 'python3', 'python')) {
        $command = Get-Command $candidateName -ErrorAction SilentlyContinue
        if (-not $command) { continue }
        if ($candidateName -eq 'py') {
            $resolved = @(& $command.Source -3 -c 'import sys; print(sys.executable)' 2>$null)
        }
        else {
            $resolved = @(& $command.Source -c 'import sys; print(sys.executable)' 2>$null)
        }
        if ($LASTEXITCODE -eq 0 -and $resolved.Count -gt 0) {
            $PythonCandidates += [string]$resolved[-1]
        }
    }
    foreach ($candidate in $PythonCandidates) {
        if (-not $candidate -or -not (Test-Path -LiteralPath $candidate)) { continue }
        $versionOutput = @(& $candidate -c 'import sys; print(sys.version_info[0], sys.version_info[1])' 2>$null)
        if ($LASTEXITCODE -ne 0 -or $versionOutput.Count -eq 0) { continue }
        $versionParts = $versionOutput[-1] -split '\s+'
        if ([int]$versionParts[0] -lt 3 -or
            ([int]$versionParts[0] -eq 3 -and [int]$versionParts[1] -lt 10)) { continue }
        $PythonExe = $candidate
        break
    }
    if (-not $PythonExe) {
        throw 'Python 3.10+ was not found. Install Python 3.10 or newer and ensure py -3 or python is available.'
    }

    $DependencyCheck = @'
import importlib.util
import sys

print("PYTHON_VERSION={}.{}".format(sys.version_info[0], sys.version_info[1]))
required = ("flask", "flask_cors", "flask_sqlalchemy", "pymysql", "qrcode", "PIL")
for name in required:
    if importlib.util.find_spec(name) is None:
        print("MISSING=" + name)
'@
    [System.IO.File]::WriteAllText($DependencyCheckPath, $DependencyCheck, (New-Object System.Text.UTF8Encoding($false)))
    $DependencyOutput = @(& $PythonExe $DependencyCheckPath 2>$null)
    if ($LASTEXITCODE -ne 0) {
        throw "Could not check Python dependencies using '$PythonExe'."
    }
    $MissingModules = @($DependencyOutput | Where-Object { $_ -like 'MISSING=*' } | ForEach-Object { $_ -replace '^MISSING=', '' })
    if ($MissingModules.Count -gt 0) {
        throw ("Missing Python module(s): {0}. Install the backend requirements into this Python environment with: & `"{1}`" -m pip install -r `"{2}`"" -f ($MissingModules -join ', '), $PythonExe, $BackendRequirements)
    }

    $FlutterExe = $null
    $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
    if ($flutterCommand) {
        $FlutterExe = $flutterCommand.Source
    }
    else {
        $localProperties = Join-Path $ProjectRoot 'android\local.properties'
        if (Test-Path -LiteralPath $localProperties) {
            $sdkLine = Get-Content -LiteralPath $localProperties |
                Where-Object { $_ -match '^flutter\.sdk=' } |
                Select-Object -First 1
            if ($sdkLine) {
                $flutterSdk = ($sdkLine -replace '^flutter\.sdk=', '').Replace('\\', '\')
                $candidateFlutter = Join-Path $flutterSdk 'bin\flutter.bat'
                if (Test-Path -LiteralPath $candidateFlutter) { $FlutterExe = $candidateFlutter }
            }
        }
    }
    if (-not $FlutterExe -or -not (Test-Path -LiteralPath $FlutterExe)) {
        throw 'Flutter was not found. Install Flutter, add flutter\bin to PATH, or correct flutter.sdk in android\local.properties.'
    }

    $backendPortOpen = (Test-TcpPort -Address '127.0.0.1' -Port 5000) -or
        (Test-TcpPort -Address $WifiIp -Port 5000)
    if ($backendPortOpen) {
        try {
            $existingHealth = Get-LocalHttpResponse -Url 'http://127.0.0.1:5000/'
            $healthJson = $existingHealth.Body | ConvertFrom-Json
            if ($existingHealth.StatusCode -ne 200 -or
                $healthJson.status -ne 'EnzyXNova backend is running') {
                throw 'A different service is already listening on port 5000.'
            }
            Write-Host 'Reusing the already-running EnzyXNova backend on port 5000.'
        }
        catch {
            throw "Port 5000 is occupied, but the EnzyXNova health endpoint could not be verified. Stop its owner or free port 5000. $($_.Exception.Message)"
        }
    }
    else {
        $runnerText = @'
import os
import runpy
import sys

os.environ["PORT"] = "5000"
os.environ.pop("DATABASE_URL", None)
runpy.run_path(sys.argv[1], run_name="__main__")
'@
        [System.IO.File]::WriteAllText($BackendRunner, $runnerText, (New-Object System.Text.UTF8Encoding($false)))
        $backendProcess = Start-Process -FilePath $PythonExe `
            -ArgumentList @('-u', "`"$BackendRunner`"", "`"$BackendEntry`"") `
            -WorkingDirectory $BackendRoot -PassThru -WindowStyle Hidden `
            -RedirectStandardOutput $BackendStdout -RedirectStandardError $BackendStderr
        $BackendPid = $backendProcess.Id
        $BackendStartedHere = $true
        Write-Host "Started Flask backend (PID $BackendPid) on 0.0.0.0:5000."

        $backendReady = $false
        for ($attempt = 0; $attempt -lt 30; $attempt++) {
            if ($backendProcess.HasExited) {
                $backendError = if (Test-Path -LiteralPath $BackendStderr) { Get-Content -LiteralPath $BackendStderr -Raw } else { '' }
                throw "Flask exited during startup. Check Python dependencies and backend logs at '$BackendStderr'. $backendError"
            }
            try {
                $backendHealth = Get-LocalHttpResponse -Url "$BackendUrl/"
                $healthJson = $backendHealth.Body | ConvertFrom-Json
                if ($backendHealth.StatusCode -eq 200 -and
                    $healthJson.status -eq 'EnzyXNova backend is running') {
                    $backendReady = $true
                    break
                }
            }
            catch { }
            Start-Sleep -Seconds 1
        }
        if (-not $backendReady) {
            throw "Flask did not return its health response at $BackendUrl/. Check the backend log at '$BackendStderr' and Windows Firewall."
        }
    }

    try {
        $wifiHealth = Get-LocalHttpResponse -Url "$BackendUrl/"
        $wifiHealthJson = $wifiHealth.Body | ConvertFrom-Json
        if ($wifiHealth.StatusCode -ne 200 -or
            $wifiHealthJson.status -ne 'EnzyXNova backend is running') {
            throw 'Unexpected health response.'
        }
    }
    catch {
        throw "The EnzyXNova backend is not reachable at its Wi-Fi address $BackendUrl. Confirm it listens on 0.0.0.0:5000 and allow Python through Windows Firewall. $($_.Exception.Message)"
    }

    New-Item -ItemType Directory -Force -Path $PublicRoot, $RuntimeRoot | Out-Null
    Write-Host "Building a fresh Android debug APK for $BackendUrl ..."
    Push-Location $ProjectRoot
    try {
        & $FlutterExe build apk --debug "--dart-define=API_BASE_URL=$BackendUrl"
        if ($LASTEXITCODE -ne 0) {
            throw "Flutter debug APK build failed with exit code $LASTEXITCODE. Check Flutter/Android SDK setup and build output."
        }
    }
    finally {
        Pop-Location
    }

    $BuiltApk = Join-Path $ProjectRoot 'build\app\outputs\flutter-apk\app-debug.apk'
    if (-not (Test-Path -LiteralPath $BuiltApk)) {
        throw "Flutter reported success but the expected APK was not created: '$BuiltApk'."
    }
    Copy-Item -LiteralPath $BuiltApk -Destination $ApkPath -Force
    if ((Get-Item -LiteralPath $ApkPath).Length -le 0) {
        throw 'The copied APK is empty.'
    }

    $QrGeneratorSource = @'
import qrcode
import sys

target_url, image_path = sys.argv[1], sys.argv[2]
code = qrcode.QRCode(box_size=8, border=4)
code.add_data(target_url)
code.make(fit=True)
code.make_image(fill_color="black", back_color="white").save(image_path)
'@
    [System.IO.File]::WriteAllText($QrGenerator, $QrGeneratorSource, (New-Object System.Text.UTF8Encoding($false)))
    & $PythonExe $QrGenerator $DownloadUrl $QrPath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $QrPath)) {
        throw 'QR generation failed. Confirm the qrcode[pil] dependency is installed in the selected Python environment.'
    }

    if ((Test-TcpPort -Address '127.0.0.1' -Port $DownloadPort) -or
        (Test-TcpPort -Address $WifiIp -Port $DownloadPort)) {
        throw "Download port $DownloadPort became occupied during the build. Rerun with -DownloadPort and an unused port."
    }
    $PublicRootPython = $PublicRoot.Replace('\', '/')
    $serverRunnerText = @"
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

RUN_ID = "$RunId"
handler = partial(SimpleHTTPRequestHandler, directory=r"$PublicRootPython")
server = ThreadingHTTPServer(("0.0.0.0", $DownloadPort), handler)
server.serve_forever()
"@
    [System.IO.File]::WriteAllText($DownloadServerRunner, $serverRunnerText, (New-Object System.Text.UTF8Encoding($false)))
    $serverProcess = Start-Process -FilePath $PythonExe `
        -ArgumentList @('-u', "`"$DownloadServerRunner`"") `
        -WorkingDirectory $PublicRoot -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput $ServerStdout -RedirectStandardError $ServerStderr
    $ServerPid = $serverProcess.Id
    $ServerStartedHere = $true

    $downloadReady = $false
    for ($attempt = 0; $attempt -lt 15; $attempt++) {
        if ($serverProcess.HasExited) {
            throw "The APK download server exited. Check '$ServerStderr' and ensure the port is available."
        }
        try {
            $downloadResponse = Get-LocalHttpResponse -Url $DownloadUrl -Method 'HEAD'
            if ($downloadResponse.StatusCode -eq 200 -and
                $downloadResponse.ContentLength -eq (Get-Item -LiteralPath $ApkPath).Length) {
                $downloadReady = $true
                break
            }
        }
        catch { }
        Start-Sleep -Seconds 1
    }
    if (-not $downloadReady) {
        throw "The APK download URL did not return the copied APK: $DownloadUrl. Check Windows Firewall and '$ServerStderr'."
    }

    $state = [pscustomobject]@{
        BackendPid = if ($BackendStartedHere) { $BackendPid } else { 0 }
        BackendMarker = $BackendMarker
        DownloadServerPid = $ServerPid
        DownloadServerMarker = $ServerMarker
        DownloadServerExtraMarker = $ServerExtraMarker
        DownloadPort = $DownloadPort
        PublicRoot = $PublicRoot
        BackendEntry = $BackendEntry
    }
    $state | ConvertTo-Json | Set-Content -LiteralPath $StatePath -Encoding UTF8

    Write-Host ''
    Write-Host 'EnzyXNova local Android distribution is ready.'
    Write-Host "Backend health: $BackendUrl/"
    Write-Host "Laptop Wi-Fi IPv4: $WifiIp"
    Write-Host "APK download URL: $DownloadUrl"
    Write-Host "QR image: $QrPath"
    Write-Host 'Open the QR PNG on this laptop or display it on another screen for scanning.'
    Write-Host "APK copy: $ApkPath"
    Write-Host "Download server PID: $ServerPid (port $DownloadPort)"
    Write-Host 'Scan the QR code while your phone is on the same Wi-Fi network.'
    Write-Host 'If blocked, allow the selected Python executable through Windows Defender Firewall on Private networks, or add an inbound TCP rule for ports 5000 and the download port.'
    Write-Host 'Stop only workflow-owned processes with: .\stop_enzyxnova.ps1'
}
catch {
    if ($ServerStartedHere) {
        Stop-StartedProcess -ExpectedMarker $ServerMarker -ExpectedExtraMarker $ServerExtraMarker
    }
    if ($BackendStartedHere) {
        Stop-StartedProcess -ExpectedMarker $BackendMarker
    }
    Remove-Item -LiteralPath $StatePath -Force -ErrorAction SilentlyContinue
    foreach ($helper in @($BackendRunner, $DownloadServerRunner)) {
        if (Test-Path -LiteralPath $helper) {
            Remove-Item -LiteralPath $helper -Force -ErrorAction SilentlyContinue
        }
    }
    Write-Error $_
    exit 1
}
