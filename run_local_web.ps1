param(
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $projectRoot

function Test-PortOpen {
    param([int]$Port)
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $async = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
        $connected = $async.AsyncWaitHandle.WaitOne(400, $false)
        if ($connected) {
            $client.EndConnect($async)
            $client.Close()
            return $true
        }
        $client.Close()
        return $false
    } catch {
        return $false
    }
}

$emulatorsRunning = (Test-PortOpen 9099) -and (Test-PortOpen 8080) -and (Test-PortOpen 9199)
if (-not $emulatorsRunning) {
    Write-Host 'Starting local Firebase emulators (Auth, Firestore, Storage)...' -ForegroundColor Cyan
    Start-Process -FilePath 'powershell.exe' -ArgumentList @(
        '-NoExit',
        '-Command',
        "Set-Location '$projectRoot'; npx --yes firebase-tools@14 emulators:start --only auth,firestore,storage --project demo-ts-learning"
    ) | Out-Null

    $deadline = (Get-Date).AddSeconds(90)
    while (-not ((Test-PortOpen 9099) -and (Test-PortOpen 8080) -and (Test-PortOpen 9199))) {
        if ((Get-Date) -gt $deadline) {
            throw 'Timed out waiting for Firebase emulators on ports 9099, 8080, and 9199.'
        }
        Start-Sleep -Seconds 2
    }
} else {
    Write-Host 'Firebase emulators are already running.' -ForegroundColor Green
}

Write-Host 'Seeding demo teacher and admin accounts into local emulators...' -ForegroundColor Cyan
node .\tool\seed_demo_accounts.mjs
if ($LASTEXITCODE -ne 0) {
    throw 'Failed to seed demo accounts into the local emulators.'
}

if (-not $NoBrowser) {
    Write-Host 'Launching T&S Learning in Chrome with local Firebase emulators...' -ForegroundColor Cyan
    flutter run -d chrome --dart-define=USE_FIREBASE_EMULATORS=true
}
