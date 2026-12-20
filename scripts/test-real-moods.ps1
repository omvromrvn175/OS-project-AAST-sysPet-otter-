<#
.SYNOPSIS
  REAL mood tests for SysPet. Nothing is simulated: the script creates real load or a real
  event on this laptop, waits for the Windows collector to record it in data\history.csv /
  data\security_events.jsonl, then checks the recorded values against config\settings.json.

.EXAMPLE
  .\scripts\test-real-moods.ps1 -Case CPU
  .\scripts\test-real-moods.ps1 -Case All
  .\scripts\test-real-moods.ps1 -Case Disk -UseTemporaryThreshold

.NOTES
  Requirements: SysPet running (start-local.ps1) so the collector is writing samples.
  Scared needs the COLLECTOR window to be PowerShell as Administrator (Security log access).
  Keep the browser on http://localhost:8083 visible while a case runs.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('CPU', 'Memory', 'Disk', 'Feverish', 'Sleeping', 'Scared', 'Happy', 'All')]
    [string]$Case,
    [ValidateRange(15, 120)]
    [int]$Seconds = 30,
    # Disk only: if filling the disk to the real threshold is unsafe, lower the threshold
    # temporarily (settings.json is backed up and restored) instead of filling the disk.
    [switch]$UseTemporaryThreshold
)

$ErrorActionPreference = 'Stop'
$Case = @('CPU', 'Memory', 'Disk', 'Feverish', 'Sleeping', 'Scared', 'Happy', 'All') | Where-Object { $_ -ieq $Case } | Select-Object -First 1

$root = Split-Path -Parent $PSScriptRoot
$settingsPath = Join-Path $root 'config\settings.json'
$historyPath = Join-Path $root 'data\history.csv'
$eventsPath = Join-Path $root 'data\security_events.jsonl'
$modePath = Join-Path $root 'data\test-mode.json'
$inv = [Globalization.CultureInfo]::InvariantCulture
$utf8 = New-Object Text.UTF8Encoding($false)
$script:SettingsBackup = $null
$script:Results = @()

if (-not ('SysPetReal' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading;
public static class SysPetReal {
    private static volatile bool stopping;
    private static volatile int duty = 100;
    private static long sink;
    private static List<Thread> threads = new List<Thread>();
    private static List<IntPtr> blocks = new List<IntPtr>();

    private static void Work() {
        ulong value = 123456789;
        while (!stopping) {
            if (duty >= 100) {
                for (int i = 0; i < 10000; i++) value = unchecked(value * 6364136223846793005UL + 1);
            } else {
                System.Diagnostics.Stopwatch sw = System.Diagnostics.Stopwatch.StartNew();
                while (sw.ElapsedMilliseconds < duty && !stopping) {
                    for (int i = 0; i < 1000; i++) value = unchecked(value * 6364136223846793005UL + 1);
                }
                int rest = 100 - duty;
                if (rest > 0) Thread.Sleep(rest);
            }
        }
        sink = unchecked((long)value);
    }
    public static void StartLoad(int count, int dutyPercent, bool belowNormal) {
        StopLoad();
        stopping = false;
        duty = dutyPercent;
        for (int i = 0; i < count; i++) {
            Thread t = new Thread(Work);
            t.IsBackground = true;
            if (belowNormal) t.Priority = ThreadPriority.BelowNormal;
            threads.Add(t);
            t.Start();
        }
    }
    public static void StopLoad() {
        stopping = true;
        foreach (Thread t in threads) { if (t != null && t.IsAlive) t.Join(2000); }
        threads.Clear();
    }
    public static long AllocTouch(long bytes) {
        long chunk = 128L * 1024 * 1024;
        long done = 0;
        while (done < bytes) {
            long size = Math.Min(chunk, bytes - done);
            IntPtr p = Marshal.AllocHGlobal(new IntPtr(size));
            for (long o = 0; o < size; o += 4096) Marshal.WriteByte(p, (int)o, 1);
            blocks.Add(p);
            done += size;
        }
        return done;
    }
    public static void FreeAll() {
        foreach (IntPtr p in blocks) Marshal.FreeHGlobal(p);
        blocks.Clear();
    }
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern bool LogonUser(string user, string domain, string password, int logonType, int provider, out IntPtr token);
    [DllImport("kernel32.dll")]
    public static extern bool CloseHandle(IntPtr handle);
}
'@
}

# ---------- helpers ----------
function ConvertTo-Number($value) {
    $d = 0.0
    if ([double]::TryParse([string]$value, [Globalization.NumberStyles]::Float, $inv, [ref]$d)) { return $d }
    return $null
}

function Read-SharedLines([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    $stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]'ReadWrite,Delete')
    try {
        $reader = New-Object IO.StreamReader($stream, [Text.Encoding]::UTF8)
        $text = $reader.ReadToEnd()
    } finally { $stream.Dispose() }
    return @($text -split "`r?`n" | Where-Object { $_ -and $_.Trim() })
}

function Get-HistoryRows {
    $lines = Read-SharedLines $historyPath
    if ($lines.Count -lt 2) { return @() }
    $body = @($lines[1..($lines.Count - 1)] | Select-Object -Last 800)
    $csv = @($lines[0]) + $body
    $rows = @($csv | ConvertFrom-Csv)
    foreach ($r in $rows) {
        $t = [DateTime]::MinValue
        try { $t = [DateTimeOffset]::Parse([string]$r.timestamp, $inv).UtcDateTime } catch { }
        Add-Member -InputObject $r -NotePropertyName t -NotePropertyValue $t -Force
    }
    return $rows
}

function Get-RowsSince([DateTime]$Since) {
    return @(Get-HistoryRows | Where-Object { $_.t -ge $Since -and $_.scope -eq 'windows-host' })
}

function Get-MaxValue($rows, [string]$prop) {
    $m = $null
    foreach ($r in $rows) {
        $v = ConvertTo-Number $r.$prop
        if ($null -ne $v -and ($null -eq $m -or $v -gt $m)) { $m = $v }
    }
    return $m
}

function Get-MinValue($rows, [string]$prop) {
    $m = $null
    foreach ($r in $rows) {
        $v = ConvertTo-Number $r.$prop
        if ($null -ne $v -and ($null -eq $m -or $v -lt $m)) { $m = $v }
    }
    return $m
}

function Get-Settings { return (Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json) }

function Set-TempSettings([scriptblock]$Mutate) {
    if ($null -eq $script:SettingsBackup) { $script:SettingsBackup = [IO.File]::ReadAllText($settingsPath) }
    $obj = $script:SettingsBackup | ConvertFrom-Json
    & $Mutate $obj
    [IO.File]::WriteAllText($settingsPath, ($obj | ConvertTo-Json -Depth 10), $utf8)
}

function Restore-Settings {
    if ($null -ne $script:SettingsBackup) {
        [IO.File]::WriteAllText($settingsPath, $script:SettingsBackup, $utf8)
        $script:SettingsBackup = $null
        Write-Host 'settings.json restored to its original content.' -ForegroundColor DarkGray
    }
}

function Add-Result([string]$Name, [string]$Status, [string]$Detail) {
    $script:Results += [pscustomobject]@{ Case = $Name; Result = $Status; Detail = $Detail }
    $color = 'Yellow'
    if ($Status -eq 'PASS') { $color = 'Green' } elseif ($Status -eq 'FAIL') { $color = 'Red' }
    Write-Host ("[{0}] {1}: {2}" -f $Status, $Name, $Detail) -ForegroundColor $color
}

function Assert-Collector {
    $last = Get-HistoryRows | Select-Object -Last 1
    if ($null -eq $last -or ([DateTime]::UtcNow - $last.t).TotalSeconds -gt 30) {
        throw 'No fresh samples in data\history.csv. Start SysPet first (.\scripts\start-local.ps1) and wait for the collector to print readings.'
    }
}

function Wait-Samples([int]$Interval) { Start-Sleep -Seconds ($Interval + 3) }

# ---------- cases ----------
function Invoke-CpuCase {
    $s = Get-Settings; $limit = [double]$s.thresholds.cpu_warning_percent; $interval = [int]$s.sample_interval_seconds
    $start = [DateTime]::UtcNow
    Write-Host "CPU: loading all $([Environment]::ProcessorCount) cores for $Seconds s (threshold $limit%). Expected mood: Tired." -ForegroundColor Cyan
    [SysPetReal]::StartLoad([Environment]::ProcessorCount, 100, $false)
    try { Start-Sleep -Seconds $Seconds } finally { [SysPetReal]::StopLoad() }
    Wait-Samples $interval
    $peak = Get-MaxValue (Get-RowsSince $start) 'cpu_percent'
    if ($null -ne $peak -and $peak -ge $limit) { Add-Result 'CPU' 'PASS' "collector recorded peak CPU $peak% >= $limit%" }
    else { Add-Result 'CPU' 'FAIL' "peak CPU recorded: $peak% (needed >= $limit%)" }
}

function Invoke-MemoryCase {
    $s = Get-Settings; $limit = [double]$s.thresholds.memory_warning_percent; $interval = [int]$s.sample_interval_seconds
    $os = Get-CimInstance Win32_OperatingSystem
    $totalKB = [double]$os.TotalVisibleMemorySize; $freeKB = [double]$os.FreePhysicalMemory
    $usedPct = 100 * ($totalKB - $freeKB) / $totalKB
    $targetPct = [math]::Min(98, $limit + 3)
    $needKB = ($targetPct - $usedPct) / 100 * $totalKB
    Write-Host ("Memory: now {0:N1}% used, threshold {1}%. Expected mood: Worried." -f $usedPct, $limit) -ForegroundColor Cyan
    if ($needKB -gt 0 -and ($freeKB - $needKB) -lt 1048576) {
        Add-Result 'Memory' 'SKIP' 'Reaching the threshold would leave under 1 GB free. Close apps or lower memory_warning_percent, then retry.'
        return
    }
    $start = [DateTime]::UtcNow
    try {
        if ($needKB -gt 0) {
            $bytes = [long]($needKB * 1024)
            Write-Host ("Allocating {0:N0} MB of real memory..." -f ($bytes / 1MB))
            [void][SysPetReal]::AllocTouch($bytes)
        }
        Write-Host "Holding for $Seconds s - watch the dashboard."
        Start-Sleep -Seconds $Seconds
    } finally { [SysPetReal]::FreeAll() }
    Wait-Samples $interval
    $peak = Get-MaxValue (Get-RowsSince $start) 'mem_used_percent'
    if ($null -ne $peak -and $peak -ge $limit) { Add-Result 'Memory' 'PASS' "collector recorded memory $peak% >= $limit%" }
    else { Add-Result 'Memory' 'FAIL' "peak memory recorded: $peak% (needed >= $limit%)" }
}

function Invoke-DiskCase {
    $s = Get-Settings; $limit = [double]$s.thresholds.disk_free_warning_percent; $interval = [int]$s.sample_interval_seconds
    $drive = $env:SystemDrive
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$drive'"
    $size = [double]$disk.Size; $free = [double]$disk.FreeSpace
    $freePct = 100 * $free / $size
    Write-Host ("Disk: {0:N1}% free on {1}, threshold <= {2}%. Expected mood: Hungry." -f $freePct, $drive, $limit) -ForegroundColor Cyan
    $start = [DateTime]::UtcNow
    $need = $free - ($size * [math]::Max(0, $limit - 1) / 100)
    $tmp = [IO.Path]::GetTempPath()
    $tmpOnSystem = ([IO.Path]::GetPathRoot($tmp).TrimEnd('\') -ieq $drive)
    $safe = ($need -gt 0) -and ($need -le 40GB) -and (($free - $need) -ge 2GB) -and $tmpOnSystem
    $effectiveLimit = $limit

    if ($freePct -le $limit) {
        Write-Host 'Disk is already at or below the threshold - no filling needed.'
        Start-Sleep -Seconds $Seconds
    }
    elseif ($safe) {
        $path = Join-Path $tmp ('syspet-real-disk-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        Write-Host ("Reserving {0:N1} GB in a temporary file (deleted automatically)..." -f ($need / 1GB))
        $stream = [IO.FileStream]::new($path, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 4096, [IO.FileOptions]::DeleteOnClose)
        try { $stream.SetLength([long]$need); Write-Host "Holding for $Seconds s - watch the dashboard."; Start-Sleep -Seconds $Seconds }
        finally { $stream.Dispose() }
    }
    elseif ($UseTemporaryThreshold) {
        $effectiveLimit = [math]::Min(99, [math]::Ceiling($freePct) + 1)
        Write-Host "Filling the disk is unsafe here. Temporarily setting disk_free_warning_percent to $effectiveLimit (real free-space reading, higher threshold)."
        try {
            Set-TempSettings { param($o) $o.thresholds.disk_free_warning_percent = $effectiveLimit }
            Start-Sleep -Seconds $Seconds
        } finally { Restore-Settings }
    }
    else {
        $gb = [math]::Round($need / 1GB, 0)
        Add-Result 'Disk' 'SKIP' "A real fill needs about $gb GB, which is not safe. Re-run with -UseTemporaryThreshold to use a real reading against a temporarily raised threshold."
        return
    }
    Wait-Samples $interval
    $low = Get-MinValue (Get-RowsSince $start) 'disk_free_percent'
    if ($null -ne $low -and $low -le $effectiveLimit) { Add-Result 'Disk' 'PASS' "collector recorded free space $low% <= $effectiveLimit%" }
    else { Add-Result 'Disk' 'FAIL' "lowest free space recorded: $low% (needed <= $effectiveLimit%)" }
}

function Invoke-FeverishCase {
    $s = Get-Settings
    $name = [string]$s.thresholds.fever_extra_metric_name
    $limit = [double]$s.thresholds.fever_extra_warning; $interval = [int]$s.sample_interval_seconds
    $threads = [Environment]::ProcessorCount + [int]$limit + 8
    Write-Host "Feverish: no real temperature sensor is read by the collector, so this uses the REAL processor queue length (threshold $limit) as the activity proxy. fever_use_activity_proxy is switched on temporarily. Expected mood: Feverish." -ForegroundColor Cyan
    $start = [DateTime]::UtcNow
    try {
        Set-TempSettings { param($o) $o.thresholds.fever_use_activity_proxy = $true }
        [SysPetReal]::StartLoad($threads, 100, $true)
        Start-Sleep -Seconds $Seconds
    } finally { [SysPetReal]::StopLoad(); Restore-Settings }
    Wait-Samples $interval
    $rows = @(Get-RowsSince $start | Where-Object { $_.extra_metric_name -eq $name })
    $peak = Get-MaxValue $rows 'extra_metric_value'
    if ($null -ne $peak -and $peak -ge $limit) { Add-Result 'Feverish' 'PASS' "processor queue peaked at $peak >= $limit (activity proxy, not a temperature)" }
    else { Add-Result 'Feverish' 'FAIL' "processor queue peak: $peak (needed >= $limit)" }
}

function Invoke-SleepingCase {
    $s = Get-Settings; $interval = [int]$s.sample_interval_seconds
    $limit = [double]$s.thresholds.low_activity_cpu_percent
    $need = [int][math]::Ceiling([double]$s.thresholds.sleep_after_minutes * 60 / $interval)
    $wait = ($need + 2) * $interval
    Write-Host "Sleeping: leave the laptop idle for about $wait s (need $need samples with CPU < $limit%). Close heavy apps. Expected mood: Sleeping." -ForegroundColor Cyan
    $start = [DateTime]::UtcNow
    Start-Sleep -Seconds $wait
    $rows = @(Get-RowsSince $start | Select-Object -Last $need)
    $peak = Get-MaxValue $rows 'cpu_percent'
    if ($rows.Count -ge $need -and $null -ne $peak -and $peak -lt $limit) { Add-Result 'Sleeping' 'PASS' "last $need samples all below $limit% (highest $peak%)" }
    elseif ($rows.Count -lt $need) { Add-Result 'Sleeping' 'FAIL' "only $($rows.Count) of $need samples recorded - is the collector running?" }
    else { Add-Result 'Sleeping' 'FAIL' "CPU reached $peak% during the idle window (needed < $limit%). Something was busy; retry with less running." }
}

function Invoke-ScaredCase {
    $s = Get-Settings
    $recent = [int]$s.security_recent_seconds
    Write-Host 'Scared: creating real failed sign-in attempts (Windows event 4625) with a nonexistent account. Expected mood: Scared.' -ForegroundColor Cyan
    Write-Host 'The COLLECTOR window must be running as Administrator, otherwise it cannot read the Security log.' -ForegroundColor Yellow
    $start = [DateTime]::UtcNow
    for ($i = 1; $i -le 2; $i++) {
        $token = [IntPtr]::Zero
        $ok = [SysPetReal]::LogonUser('syspet_test_no_such_user', '.', 'WrongPassword!123', 3, 0, [ref]$token)
        if ($ok -and $token -ne [IntPtr]::Zero) { [void][SysPetReal]::CloseHandle($token) }
        Start-Sleep -Milliseconds 500
    }
    $found = $null
    $deadline = [DateTime]::UtcNow.AddSeconds(30)
    while ([DateTime]::UtcNow -lt $deadline -and $null -eq $found) {
        Start-Sleep -Seconds 2
        foreach ($line in (Read-SharedLines $eventsPath)) {
            if ($line -match '"event_id":\s*4625' -and $line -match '"timestamp":"([^"]+)"') {
                $ts = [DateTimeOffset]::Parse($Matches[1], $inv).UtcDateTime
                if ($ts -ge $start.AddSeconds(-1)) { $found = $line }
            }
        }
    }
    if ($null -ne $found) {
        Add-Result 'Scared' 'PASS' "collector logged a real 4625 event; the dashboard shows Scared for about $recent s"
        $left = [int][math]::Max(0, 30 - ([DateTime]::UtcNow - $start).TotalSeconds)
        if ($left -gt 0) { Write-Host "Keeping this window open for $left s so you can watch the dashboard."; Start-Sleep -Seconds $left }
    } else {
        Add-Result 'Scared' 'FAIL' 'No 4625 event reached data\security_events.jsonl. Run the collector as Administrator and check that failure auditing is on: auditpol /get /subcategory:"Logon"'
    }
}

function Invoke-HappyCase {
    $s = Get-Settings; $interval = [int]$s.sample_interval_seconds
    $cpuLimit = [double]$s.thresholds.cpu_warning_percent; $memLimit = [double]$s.thresholds.memory_warning_percent
    $diskLimit = [double]$s.thresholds.disk_free_warning_percent; $low = [double]$s.thresholds.low_activity_cpu_percent
    $recent = [int]$s.security_recent_seconds
    Write-Host "Happy: light steady work (about 20% duty) so CPU sits between $low% and $cpuLimit% - not idle (Sleeping) and not busy (Tired). Expected mood: Happy." -ForegroundColor Cyan
    $start = [DateTime]::UtcNow
    $hold = [math]::Max($Seconds, 4 * $interval)
    [SysPetReal]::StartLoad([Environment]::ProcessorCount, 20, $true)
    try { Start-Sleep -Seconds $hold } finally { [SysPetReal]::StopLoad() }
    Wait-Samples $interval
    $rows = @(Get-RowsSince $start)
    $cpuMax = Get-MaxValue $rows 'cpu_percent'; $memMax = Get-MaxValue $rows 'mem_used_percent'; $diskMin = Get-MinValue $rows 'disk_free_percent'
    $recentSecurity = $false
    foreach ($line in (Read-SharedLines $eventsPath)) {
        if ($line -match '"timestamp":"([^"]+)"') {
            $ts = [DateTimeOffset]::Parse($Matches[1], $inv).UtcDateTime
            if ($ts -ge $start.AddSeconds(-$recent)) { $recentSecurity = $true }
        }
    }
    $problems = @()
    if ($rows.Count -lt 2) { $problems += 'too few samples' }
    if ($null -ne $cpuMax -and $cpuMax -ge $cpuLimit) { $problems += "CPU reached $cpuMax% (>= $cpuLimit%, Tired)" }
    if ($null -ne $cpuMax -and $cpuMax -lt $low) { $problems += "CPU never reached $low% so the pet would be Sleeping" }
    if ($null -ne $memMax -and $memMax -ge $memLimit) { $problems += "memory $memMax% (>= $memLimit%, Worried)" }
    if ($null -ne $diskMin -and $diskMin -le $diskLimit) { $problems += "disk free $diskMin% (<= $diskLimit%, Hungry)" }
    if ($recentSecurity) { $problems += "a security event is less than $recent s old (Scared); wait and retry" }
    if ($problems.Count -eq 0) { Add-Result 'Happy' 'PASS' "no mood condition active (CPU peak $cpuMax%, memory $memMax%, disk free $diskMin%)" }
    else { Add-Result 'Happy' 'FAIL' ($problems -join '; ') }
}

# ---------- run ----------
try {
    [IO.File]::WriteAllText($modePath, '{"enabled":false}', $utf8)   # make sure simulated test mode is OFF
    Assert-Collector
    Write-Host 'REAL test. Watch http://localhost:8083 while this runs.' -ForegroundColor Cyan
    $order = if ($Case -eq 'All') { @('CPU', 'Memory', 'Disk', 'Feverish', 'Happy', 'Sleeping', 'Scared') } else { @($Case) }
    foreach ($item in $order) {
        switch ($item) {
            'CPU'      { Invoke-CpuCase }
            'Memory'   { Invoke-MemoryCase }
            'Disk'     { Invoke-DiskCase }
            'Feverish' { Invoke-FeverishCase }
            'Sleeping' { Invoke-SleepingCase }
            'Scared'   { Invoke-ScaredCase }
            'Happy'    { Invoke-HappyCase }
        }
        if ($order.Count -gt 1 -and $item -ne $order[-1]) { Write-Host 'Settling for 10 s...' -ForegroundColor DarkGray; Start-Sleep -Seconds 10 }
    }
}
finally {
    [SysPetReal]::StopLoad()
    [SysPetReal]::FreeAll()
    Restore-Settings
}

Write-Host ''
$script:Results | Format-Table -AutoSize -Wrap
if (@($script:Results | Where-Object { $_.Result -eq 'FAIL' }).Count -gt 0) { exit 1 }
