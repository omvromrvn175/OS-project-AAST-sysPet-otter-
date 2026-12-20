param(
    [ValidateSet('Start', 'Stop')]
    [string]$Action = 'Start'
)

$ErrorActionPreference = 'Stop'
$containerName = 'syspet-synthetic-demo'
$demoRoot = Join-Path $env:TEMP 'syspet-synthetic-demo'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$webRoot = (Resolve-Path (Join-Path $repoRoot 'web')).Path

function Stop-Demo {
    $existing = docker ps -aq --filter "name=^/$containerName$"
    if ($existing) { docker rm -f $containerName | Out-Null }
    $tempRoot = [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\') + '\'
    if (Test-Path -LiteralPath $demoRoot) {
        $resolved = (Resolve-Path -LiteralPath $demoRoot).Path
        if (-not $resolved.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase) -or
            (Split-Path -Leaf $resolved) -ne 'syspet-synthetic-demo') {
            throw "Refusing to remove unexpected path: $resolved"
        }
        [IO.Directory]::Delete($resolved, $true)
    }
    Write-Host 'Synthetic demo stopped; its temporary fixtures were deleted.' -ForegroundColor Green
}

function Write-Utf8NoBom([string]$Path, [string]$Content) {
    [IO.File]::WriteAllText($Path, $Content, [Text.UTF8Encoding]::new($false))
}

if ($Action -eq 'Stop') { Stop-Demo; exit 0 }

if (docker ps -q --filter "name=^/$containerName$") {
    Write-Host 'The demo is already running.' -ForegroundColor Yellow
    Write-Host 'Open http://localhost:8081/?case=cpu (or change cpu to memory, disk, temperature, scared, sleeping, or happy).'
    Write-Host 'To clean up: .\scripts\demo-synthetic-metrics.ps1 -Action Stop'
    exit 0
}

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Docker Desktop is required for this demo.' }
docker info *> $null
if ($LASTEXITCODE -ne 0) { throw 'Start Docker Desktop, wait until it is running, then retry.' }
if (Test-Path -LiteralPath $demoRoot) { Stop-Demo }
New-Item -ItemType Directory -Path $demoRoot | Out-Null

$now = [DateTime]::UtcNow
$header = 'timestamp,scope,cpu_percent,mem_used_percent,disk_free_percent,net_rx_bytes_per_sec,net_tx_bytes_per_sec,load_1m,temp_c,extra_metric_name,extra_metric_value'
$cases = @('happy', 'cpu', 'memory', 'disk', 'temperature', 'scared', 'sleeping')
foreach ($case in $cases) {
    $caseDir = Join-Path $demoRoot $case
    New-Item -ItemType Directory -Path $caseDir | Out-Null
    $rows = [Collections.Generic.List[string]]::new()
    if ($case -eq 'sleeping') {
        for ($i = 29; $i -ge 0; $i--) {
            $stamp = $now.AddSeconds(-10 * $i).ToString("yyyy-MM-dd'T'HH:mm:ss'Z'")
            $rows.Add("$stamp,synthetic-test,2,35,80,0,0,0.10,,,")
        }
    } else {
        $stamp = $now.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'")
        $cpu = if ($case -eq 'cpu') { 88 } else { 20 }
        $memory = if ($case -eq 'memory') { 95 } else { 45 }
        $disk = if ($case -eq 'disk') { 5 } else { 80 }
        $temp = if ($case -eq 'temperature') { '90' } else { '' }
        $rows.Add("$stamp,synthetic-test,$cpu,$memory,$disk,0,0,0.30,$temp,,")
    }
    Write-Utf8NoBom (Join-Path $caseDir 'history.csv') ([string]::Join("`n", @($header) + $rows) + "`n")
    Write-Utf8NoBom (Join-Path $caseDir 'alerts.log') ''
    Write-Utf8NoBom (Join-Path $caseDir 'prediction.json') '{}'
    $events = if ($case -eq 'scared') {
        $event = @{ timestamp = $now.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'"); check = 'demo'; severity = 'warning'; event_type = 'synthetic_demo'; subject = 'demo-only'; message = 'Synthetic demo event (not a real security finding).' } | ConvertTo-Json -Compress
        $event
    } else { '' }
    Write-Utf8NoBom (Join-Path $caseDir 'security_events.jsonl') $events
}

$settings = @{
    sample_interval_seconds = 10
    stale_after_seconds = 3600
    thresholds = @{
        cpu_warning_percent = 80; memory_warning_percent = 90; disk_free_warning_percent = 10
        temperature_warning_c = 85; fever_extra_metric_name = 'cpu_runnable_processes'; fever_extra_warning = 6
        low_activity_cpu_percent = 5; sleep_after_minutes = 5
    }
    thresholds_are_provisional = $true
    notes = 'All samples in this isolated demo are synthetic.'
} | ConvertTo-Json -Depth 5
Write-Utf8NoBom (Join-Path $demoRoot 'settings.json') $settings

$nginx = @'
pid /tmp/nginx.pid;
events { worker_connections 256; }
http {
  include /etc/nginx/mime.types;
  default_type application/octet-stream;
  map $arg_case $history_file {
    default /var/lib/syspet-data/happy/history.csv;
    happy /var/lib/syspet-data/happy/history.csv;
    cpu /var/lib/syspet-data/cpu/history.csv;
    memory /var/lib/syspet-data/memory/history.csv;
    disk /var/lib/syspet-data/disk/history.csv;
    temperature /var/lib/syspet-data/temperature/history.csv;
    scared /var/lib/syspet-data/scared/history.csv;
    sleeping /var/lib/syspet-data/sleeping/history.csv;
  }
  map $arg_case $alerts_file {
    default /var/lib/syspet-data/happy/alerts.log;
    happy /var/lib/syspet-data/happy/alerts.log;
    cpu /var/lib/syspet-data/cpu/alerts.log;
    memory /var/lib/syspet-data/memory/alerts.log;
    disk /var/lib/syspet-data/disk/alerts.log;
    temperature /var/lib/syspet-data/temperature/alerts.log;
    scared /var/lib/syspet-data/scared/alerts.log;
    sleeping /var/lib/syspet-data/sleeping/alerts.log;
  }
  map $arg_case $events_file {
    default /var/lib/syspet-data/happy/security_events.jsonl;
    happy /var/lib/syspet-data/happy/security_events.jsonl;
    cpu /var/lib/syspet-data/cpu/security_events.jsonl;
    memory /var/lib/syspet-data/memory/security_events.jsonl;
    disk /var/lib/syspet-data/disk/security_events.jsonl;
    temperature /var/lib/syspet-data/temperature/security_events.jsonl;
    scared /var/lib/syspet-data/scared/security_events.jsonl;
    sleeping /var/lib/syspet-data/sleeping/security_events.jsonl;
  }
  map $arg_case $prediction_file {
    default /var/lib/syspet-data/happy/prediction.json;
    happy /var/lib/syspet-data/happy/prediction.json;
    cpu /var/lib/syspet-data/cpu/prediction.json;
    memory /var/lib/syspet-data/memory/prediction.json;
    disk /var/lib/syspet-data/disk/prediction.json;
    temperature /var/lib/syspet-data/temperature/prediction.json;
    scared /var/lib/syspet-data/scared/prediction.json;
    sleeping /var/lib/syspet-data/sleeping/prediction.json;
  }
  server {
    listen 8080;
    root /usr/share/nginx/html;
    index index.html;
    add_header Cache-Control "no-store" always;
    location = /data/history.csv { alias $history_file; }
    location = /data/alerts.log { alias $alerts_file; }
    location = /data/security_events.jsonl { alias $events_file; }
    location = /data/prediction.json { alias $prediction_file; }
    location = /config/settings.json { alias /var/lib/syspet-config/settings.json; }
    location / { try_files $uri $uri/ =404; }
  }
}
'@
$nginxPath = Join-Path $demoRoot 'nginx.conf'
Write-Utf8NoBom $nginxPath $nginx

$webMount = "type=bind,source=$webRoot,target=/usr/share/nginx/html,readonly"
$dataMount = "type=bind,source=$demoRoot,target=/var/lib/syspet-data,readonly"
$settingsMount = "type=bind,source=$(Join-Path $demoRoot 'settings.json'),target=/var/lib/syspet-config/settings.json,readonly"
$nginxMount = "type=bind,source=$nginxPath,target=/etc/nginx/nginx.conf,readonly"
docker run -d --name $containerName --restart no -p 127.0.0.1:8081:8080 --mount $webMount --mount $dataMount --mount $settingsMount --mount $nginxMount nginxinc/nginx-unprivileged:1.27-alpine | Out-Null
if ($LASTEXITCODE -ne 0) { Stop-Demo; throw 'Could not start the isolated synthetic demo server.' }
Start-Sleep -Seconds 1
$running = docker inspect --format '{{.State.Running}}' $containerName 2>$null
if ($running -ne 'true') { docker logs $containerName; Stop-Demo; throw 'The isolated test server failed to start.' }

Write-Host "Synthetic demo is ready at http://localhost:8081/?case=happy" -ForegroundColor Green
Write-Host 'Mood cases: happy, cpu (88%), memory (95%), disk (5% free), temperature (90 C), scared, sleeping (5 minutes of low CPU).'
Write-Host 'Change the case in the URL; allow up to 5 seconds for the dashboard refresh.'
Write-Host 'Example: http://localhost:8081/?case=cpu'
Write-Host 'Cleanup after the demo: .\scripts\demo-synthetic-metrics.ps1 -Action Stop'
Write-Host 'Open the happy link above in your browser to begin.'
