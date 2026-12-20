$ErrorActionPreference = 'Stop'

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw 'Docker Desktop is required. Start it, wait until it is ready, and retry.'
}
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    throw 'Docker is not ready. Start Docker Desktop, wait for it to finish starting, and retry.'
}

$containerName = 'syspet-real-cpu-test'
if (docker ps -aq --filter "name=^/$containerName$") {
    throw "A container named $containerName already exists. Inspect or remove that test container before retrying."
}

$cores = [int](docker info --format '{{.NCPU}}')
if ($cores -lt 1) { throw 'Docker did not report a usable CPU count.' }

Write-Host "Starting a 15-second real CPU workload inside Docker ($cores worker(s))." -ForegroundColor Yellow
Write-Host 'Watch the normal dashboard at http://localhost:8080; allow about 10-15 seconds for its next sample.'
Write-Host 'The workload stops automatically. Press Ctrl+C to stop it early.'

$cpuScript = 'i=0; while [ "$i" -lt "$1" ]; do (while :; do :; done) & i=$((i+1)); done; sleep 15; for p in $(jobs -p); do kill "$p" 2>/dev/null || true; done'
$dockerArgs = @(
    'run', '--rm', '--name', $containerName, '--cpus', [string]$cores,
    'alpine:3.22', 'sh', '-c', $cpuScript, 'workers', [string]$cores
)
& docker @dockerArgs
if ($LASTEXITCODE -ne 0) {
    throw 'The CPU workload did not finish normally. Check Docker Desktop and try again.'
}

Write-Host 'CPU workload finished; Docker removed the temporary test container.' -ForegroundColor Green
