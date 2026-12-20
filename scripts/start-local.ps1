$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$runtime = Join-Path $root '.runtime'
$pidFile = Join-Path $runtime 'collector.pid'
$collector = Join-Path $PSScriptRoot 'windows-host-collector.ps1'
New-Item -ItemType Directory -Force -Path $runtime | Out-Null

& docker compose -f (Join-Path $root 'docker-compose.windows.local.yml') up --build -d
if ($LASTEXITCODE -ne 0) { throw 'Docker Compose failed to start.' }

$active = $false
if (Test-Path -LiteralPath $pidFile) {
    $collectorId = [int](Get-Content -LiteralPath $pidFile)
    $process = Get-CimInstance Win32_Process -Filter "ProcessId=$collectorId" -ErrorAction SilentlyContinue
    $active = $process -and $process.CommandLine -and $process.CommandLine.IndexOf($collector, [StringComparison]::OrdinalIgnoreCase) -ge 0
}
if (-not $active) {
    $process = Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$collector`"") -WindowStyle Hidden -RedirectStandardOutput (Join-Path $runtime 'collector.out.log') -RedirectStandardError (Join-Path $runtime 'collector.err.log') -PassThru
    [IO.File]::WriteAllText($pidFile, [string]$process.Id)
}
Write-Host 'SysPet is available at http://localhost:8083'
