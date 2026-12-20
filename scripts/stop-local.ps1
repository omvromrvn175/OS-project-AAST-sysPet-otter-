$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$pidFile = Join-Path $root '.runtime\collector.pid'
$collector = Join-Path $PSScriptRoot 'windows-host-collector.ps1'
if (Test-Path -LiteralPath $pidFile) {
    $collectorId = [int](Get-Content -LiteralPath $pidFile)
    $process = Get-CimInstance Win32_Process -Filter "ProcessId=$collectorId" -ErrorAction SilentlyContinue
    if ($process -and $process.CommandLine -and $process.CommandLine.IndexOf($collector, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
        Stop-Process -Id $collectorId
    }
    Remove-Item -LiteralPath $pidFile
}
& docker compose -f (Join-Path $root 'docker-compose.windows.local.yml') down
if ($LASTEXITCODE -ne 0) { throw 'Docker Compose failed to stop.' }
Write-Host 'SysPet Windows Live stopped.'
