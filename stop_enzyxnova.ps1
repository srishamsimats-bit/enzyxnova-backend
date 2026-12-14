$ErrorActionPreference = 'Stop'
$RuntimeRoot = Join-Path $PSScriptRoot 'distribution\runtime'
$StatePath = Join-Path $RuntimeRoot 'run_state.json'

if (-not (Test-Path -LiteralPath $StatePath)) {
    Write-Host 'No EnzyXNova workflow state was found. No processes were stopped.'
    exit 0
}

try {
    $state = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
}
catch {
    throw "Cannot read workflow state at '$StatePath'; no processes were stopped. Inspect the file before removing it."
}

function Stop-WorkflowProcess {
    param(
        [string]$Marker,
        [string]$Description,
        [string]$ExtraMarker
    )
    if (-not $Marker) {
        Write-Host "$Description has no workflow marker; leaving it running."
        return
    }
    $processes = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object {
        $_.CommandLine -and
        $_.CommandLine.IndexOf($Marker, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and
        (-not $ExtraMarker -or
            $_.CommandLine.IndexOf($ExtraMarker, [StringComparison]::OrdinalIgnoreCase) -ge 0)
    })
    if ($processes.Count -eq 0) {
        Write-Host "$Description is already stopped or was started outside this workflow."
        return
    }
    foreach ($process in $processes) {
        Stop-Process -Id $process.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Write-Host "Stopped $Description process group ($($processes.Count) matching process(es))."
}

Stop-WorkflowProcess -Marker ([string]$state.DownloadServerMarker) `
    -ExtraMarker ([string]$state.DownloadServerExtraMarker) -Description 'APK download server'
if ([int]$state.BackendPid -gt 0) {
    Stop-WorkflowProcess -Marker ([string]$state.BackendMarker) -Description 'Flask backend'
}
else {
    Write-Host 'Flask backend was already running before this workflow; leaving it running.'
}

foreach ($helper in @([string]$state.BackendMarker, [string]$state.DownloadServerMarker)) {
    if (-not $helper) { continue }
    $fullHelper = [System.IO.Path]::GetFullPath($helper)
    $runtimePrefix = [System.IO.Path]::GetFullPath($RuntimeRoot) + [System.IO.Path]::DirectorySeparatorChar
    if ($fullHelper.StartsWith($runtimePrefix, [StringComparison]::OrdinalIgnoreCase) -and
        (Test-Path -LiteralPath $fullHelper)) {
        Remove-Item -LiteralPath $fullHelper -Force
    }
}

Remove-Item -LiteralPath $StatePath -Force
Write-Host 'EnzyXNova workflow stopped. APK and QR files were kept in distribution\public.'
