#!/usr/bin/env bash
set -euo pipefail
seconds=${1:-30}; [[ $seconds =~ ^[0-9]+$ ]] && ((seconds>=1 && seconds<=120)) || { echo 'Use 1–120 seconds'; exit 1; }
# Each background job runs on Windows, not the WSL virtual CPU. Bounded by elapsed time.
powershell.exe -NoProfile -NonInteractive -Command "\$seconds=$seconds; \$jobs=@(); try { \$count=[Math]::Max(1,[Math]::Floor([Environment]::ProcessorCount*0.75)); Write-Host \"Windows CPU test: \$count workers\"; whoami; hostname; Get-Date; for(\$i=0;\$i -lt \$count;\$i++){ \$jobs+=Start-Job -ArgumentList \$seconds -ScriptBlock { param(\$s) \$sw=[Diagnostics.Stopwatch]::StartNew(); while(\$sw.Elapsed.TotalSeconds -lt \$s){ [void][Math]::Sqrt(123456.7) } } }; \$jobs | Wait-Job | Out-Null } finally { \$jobs | Stop-Job -ErrorAction SilentlyContinue; \$jobs | Remove-Job -Force -ErrorAction SilentlyContinue }"
