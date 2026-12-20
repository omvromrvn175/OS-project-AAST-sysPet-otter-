
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('CPU', 'Memory', 'Disk', 'Temperature', 'Scared', 'Sleeping', 'Happy', 'Network', 'All', 'Reset')]
    [string]$Case,

    [ValidateRange(15, 30)]
    [int]$Seconds = 25
)

$ErrorActionPreference = 'Stop'

$Case = @('CPU', 'Memory', 'Disk', 'Temperature', 'Scared', 'Sleeping', 'Happy', 'Network', 'All', 'Reset') |
    Where-Object { $_ -ieq $Case } |
    Select-Object -First 1

$root = Split-Path -Parent $PSScriptRoot
$modeFile = Join-Path $root 'data\test-mode.json'

function Write-TestState([hashtable]$State) {
    $json = $State | ConvertTo-Json -Compress
    [IO.File]::WriteAllText(
        $modeFile,
        $json,
        [Text.UTF8Encoding]::new($false)
    )
}

if ($Case -eq 'Reset') {
    Write-TestState @{ enabled = $false }
    Write-Host 'Test mode cleared. The dashboard returns to live readings.'
    exit 0
}

if ($Case -eq 'All') {
    foreach ($item in @('CPU', 'Memory', 'Disk', 'Temperature', 'Scared', 'Sleeping', 'Happy', 'Network')) {
        & $PSCommandPath -Case $item -Seconds $Seconds
    }
    exit 0
}

try {
    $null = Invoke-WebRequest -Uri 'http://localhost:8080/' -UseBasicParsing -TimeoutSec 5
} catch {
    throw 'Start SysPet first with Docker Compose. Check http://localhost:8080/.'
}

$runId = [Guid]::NewGuid().ToString('N')
$started = [DateTime]::UtcNow

Write-TestState @{
    enabled = $true
    case = $Case
    run_id = $runId
    started_at = $started.ToString('o')
    expires_at = $started.AddSeconds($Seconds + 60).ToString('o')
}

try {
    Write-Host "Testing $Case at http://localhost:8080 for $Seconds seconds."

    if ($Case -eq 'CPU') {
        Write-Host 'CPU load is real. Allow for the next Windows sample.'

        & (Join-Path $PSScriptRoot 'test-live-metrics.ps1') -Metric CPU -Seconds $Seconds

        Write-Host 'CPU load stopped. Keeping the measured peak visible for 15 seconds.'
        Start-Sleep -Seconds 15
    }
    else {
        Write-Host 'This case uses simulated dashboard values.'
        Start-Sleep -Seconds $Seconds
    }
}
finally {
    $state = Get-Content -LiteralPath $modeFile -Raw -ErrorAction SilentlyContinue |
        ConvertFrom-Json -ErrorAction SilentlyContinue

    if ($state.run_id -eq $runId) {
        Write-TestState @{ enabled = $false }
    }

    Write-Host 'Test finished. The dashboard returns to live readings.'
}
