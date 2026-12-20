
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DataDir = Join-Path $ProjectRoot "data"
$HistoryFile = Join-Path $DataDir "history.csv"
$AlertsFile = Join-Path $DataDir "alerts.log"
$SecurityEventsFile = Join-Path $DataDir "security_events.jsonl"

$SettingsPath = Join-Path $ProjectRoot 'config\settings.json'
$Interval = 5
$CpuLimit = 35
$MemoryLimit = 80
$DiskLimit = 10
$QueueLimit = 8
$LastSecurityScan = Get-Date
$SecurityLogWarningShown = $false

function Update-ThresholdSettings {
    try {
        $settings = Get-Content -LiteralPath $SettingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $interval = [int]$settings.sample_interval_seconds
        $cpu = [double]$settings.thresholds.cpu_warning_percent
        $memory = [double]$settings.thresholds.memory_warning_percent
        $disk = [double]$settings.thresholds.disk_free_warning_percent
        $queue = [double]$settings.thresholds.fever_extra_warning

        if ($interval -lt 2 -or $cpu -le 0 -or $cpu -gt 100 -or $memory -le 0 -or $memory -gt 100 -or $disk -lt 0 -or $disk -gt 100 -or $queue -lt 1) {
            throw 'Threshold values are outside the supported range.'
        }

        $script:Interval = $interval
        $script:CpuLimit = $cpu
        $script:MemoryLimit = $memory
        $script:DiskLimit = $disk
        $script:QueueLimit = $queue
    }
    catch {
        Write-Warning "Using previous thresholds. $($_.Exception.Message)"
    }
}

New-Item -ItemType Directory -Force $DataDir | Out-Null

$Header = "timestamp,scope,cpu_percent,mem_used_percent,disk_free_percent,net_rx_bytes_per_sec,net_tx_bytes_per_sec,load_1m,temp_c,extra_metric_name,extra_metric_value"

if (!(Test-Path $HistoryFile) -or (Get-Item $HistoryFile).Length -eq 0) {
    Set-Content -Path $HistoryFile -Value $Header -Encoding utf8
}

function Get-NetworkTotals {
    $stats = Get-NetAdapterStatistics -ErrorAction SilentlyContinue
    $rx = ($stats | Measure-Object -Property ReceivedBytes -Sum).Sum
    $tx = ($stats | Measure-Object -Property SentBytes -Sum).Sum

    if ($null -eq $rx) { $rx = 0 }
    if ($null -eq $tx) { $tx = 0 }

    return @{
        Rx = [double]$rx
        Tx = [double]$tx
    }
}

function Get-CpuUsage {
    $cpu = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction SilentlyContinue

    if ($null -eq $cpu) { return "" }

    return [math]::Round([double]$cpu.PercentProcessorTime, 2)
}

# Recursively searches LibreHardwareMonitor for a specific temperature sensor.
function Find-HardwareSensorValue {
    param(
        [object]$Node,
        [string]$SensorName
    )

    if ($null -eq $Node) {
        return $null
    }

    if ($Node.Type -eq 'Temperature' -and $Node.Text -eq $SensorName) {
        return [string]$Node.Value
    }

    if ($null -ne $Node.Children) {
        foreach ($child in $Node.Children) {
            $result = Find-HardwareSensorValue -Node $child -SensorName $SensorName

            if (-not [string]::IsNullOrWhiteSpace([string]$result)) {
                return [string]$result
            }
        }
    }

    return $null
}

# Reads the real CPU Package temperature from LibreHardwareMonitor.
function Get-CpuTemperature {
    try {
        $tree = Invoke-RestMethod `
            -Uri 'http://localhost:8085/data.json' `
            -TimeoutSec 3 `
            -ErrorAction Stop

        # Prefer CPU Package.
        $raw = Find-HardwareSensorValue -Node $tree -SensorName 'CPU Package'

        # Use Core Max if CPU Package is unavailable.
        if ([string]::IsNullOrWhiteSpace([string]$raw)) {
            $raw = Find-HardwareSensorValue -Node $tree -SensorName 'Core Max'
        }

        if ([string]::IsNullOrWhiteSpace([string]$raw)) {
            return ""
        }

        $match = [regex]::Match([string]$raw, '-?\d+(?:[.,]\d+)?')

        if (-not $match.Success) {
            return ""
        }

        $numberText = $match.Value.Replace(',', '.')

        return [math]::Round(
            [double]::Parse($numberText, [cultureinfo]::InvariantCulture),
            1
        )
    }
    catch {
        return ""
    }
}

function Add-SharedLine([string]$Path, [string]$Line) {
    $bytes = [Text.UTF8Encoding]::new($false).GetBytes($Line + [Environment]::NewLine)

    for ($attempt = 0; $attempt -lt 6; $attempt++) {
        $stream = $null

        try {
            $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
            $stream = [IO.FileStream]::new($Path, [IO.FileMode]::Append, [IO.FileAccess]::Write, $share)
            $stream.Write($bytes, 0, $bytes.Length)
            $stream.Flush()
            return
        }
        catch [IO.IOException] {
            if ($attempt -eq 5) { throw }
            Start-Sleep -Milliseconds (100 * ($attempt + 1))
        }
        finally {
            if ($null -ne $stream) { $stream.Dispose() }
        }
    }
}

function Add-Alert($Metric, $Value, $Threshold, $Message) {
    $alert = @{
        timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
        source = "windows-collector"
        severity = "warning"
        metric = $Metric
        value = $Value
        threshold = $Threshold
        message = $Message
    } | ConvertTo-Json -Compress

    Add-SharedLine $AlertsFile $alert
}

function Add-SecurityEvent($EventId, $RecordId, $Message) {
    $event = @{
        timestamp = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
        source = "windows-security-log"
        check = "windows_security_log"
        severity = "warning"
        event_type = "windows_security_event"
        event_id = $EventId
        record_id = $RecordId
        message = $Message
    } | ConvertTo-Json -Compress

    Add-SharedLine $SecurityEventsFile $event
}

function Check-WindowsSecurityEvents {
    param([datetime]$Since)

    try {
        # 4625 = failed logon; 1102 = Security audit log cleared.
        $found = Get-WinEvent -FilterHashtable @{
            LogName = 'Security'
            Id = 4625, 1102
            StartTime = $Since
        } -MaxEvents 20 -ErrorAction Stop

        foreach ($entry in ($found | Sort-Object TimeCreated)) {
            $description = if ($entry.Id -eq 4625) {
                'Windows recorded a failed sign-in attempt.'
            }
            else {
                'The Windows Security audit log was cleared.'
            }

            Add-SecurityEvent $entry.Id $entry.RecordId $description
        }

        return $true
    }
    catch {
        if ($_.FullyQualifiedErrorId -like '*NoMatchingEventsFound*') {
            return $true
        }

        if (-not $SecurityLogWarningShown) {
            Write-Warning "Cannot read the Windows Security log. Run PowerShell as Administrator if you want real Scared-event monitoring."
            $script:SecurityLogWarningShown = $true
        }

        return $false
    }
}

$cpuAlerted = $false
$memoryAlerted = $false
$diskAlerted = $false
$queueAlerted = $false

$previousNetwork = Get-NetworkTotals
$previousTime = Get-Date

Write-Host "SysPet Windows Collector started."
Write-Host "Monitoring your actual Windows laptop every $Interval seconds."
Write-Host "CPU temperature source: LibreHardwareMonitor (localhost:8085)."
Write-Host "Scared mood reads Windows Security events 4625/1102 when permissions allow."
Write-Host "Press Ctrl+C to stop."

while ($true) {
    try {
        Update-ThresholdSettings

        $now = Get-Date
        $elapsed = ($now - $previousTime).TotalSeconds

        if ($elapsed -le 0) { $elapsed = $Interval }

        $cpu = Get-CpuUsage
        $temperature = Get-CpuTemperature

        $os = Get-CimInstance Win32_OperatingSystem
        $totalMemory = [double]$os.TotalVisibleMemorySize
        $freeMemory = [double]$os.FreePhysicalMemory
        $memory = [math]::Round((100 * ($totalMemory - $freeMemory) / $totalMemory), 2)

        $systemDrive = $env:SystemDrive
        $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$systemDrive'"
        $diskFree = [math]::Round((100 * [double]$disk.FreeSpace / [double]$disk.Size), 2)

        $queue = Get-CimInstance Win32_PerfFormattedData_PerfOS_System -ErrorAction SilentlyContinue
        $runnable = if ($null -ne $queue) {
            [double]$queue.ProcessorQueueLength
        }
        else {
            $null
        }

        $currentNetwork = Get-NetworkTotals

        $rxRate = [math]::Round(
            [math]::Max(0, ($currentNetwork.Rx - $previousNetwork.Rx) / $elapsed), 2
        )

        $txRate = [math]::Round(
            [math]::Max(0, ($currentNetwork.Tx - $previousNetwork.Tx) / $elapsed), 2
        )

        $timestamp = $now.ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")

        $extraValue = if ($null -ne $runnable) {
            $runnable.ToString([cultureinfo]::InvariantCulture)
        }
        else {
            ""
        }

        # Convert temperature to a CSV-safe decimal value.
        $temperatureValue = if ($null -ne $temperature -and "$temperature" -ne "") {
            ([double]$temperature).ToString([cultureinfo]::InvariantCulture)
        }
        else {
            ""
        }

        # CSV column order must match the existing history.csv header.
        $values = @(
            $timestamp,
            "windows-host",
            $cpu,
            $memory.ToString([cultureinfo]::InvariantCulture),
            $diskFree.ToString([cultureinfo]::InvariantCulture),
            $rxRate.ToString([cultureinfo]::InvariantCulture),
            $txRate.ToString([cultureinfo]::InvariantCulture),
            "",
            $temperatureValue,
            "cpu_runnable_processes",
            $extraValue
        )

        Add-SharedLine $HistoryFile ($values -join ",")

        if ($cpu -ne "" -and [double]$cpu -ge $CpuLimit) {
            if (!$cpuAlerted) {
                Add-Alert "cpu_percent" $cpu $CpuLimit "Windows CPU usage crossed the warning level."
            }
            $cpuAlerted = $true
        }
        else {
            $cpuAlerted = $false
        }

        if ($memory -ge $MemoryLimit) {
            if (!$memoryAlerted) {
                Add-Alert "mem_used_percent" $memory $MemoryLimit "Windows memory usage crossed the warning level."
            }
            $memoryAlerted = $true
        }
        else {
            $memoryAlerted = $false
        }

        if ($diskFree -le $DiskLimit) {
            if (!$diskAlerted) {
                Add-Alert "disk_free_percent" $diskFree $DiskLimit "Windows system drive free space is low."
            }
            $diskAlerted = $true
        }
        else {
            $diskAlerted = $false
        }

        if ($null -ne $runnable -and $runnable -ge $QueueLimit) {
            if (!$queueAlerted) {
                Add-Alert "cpu_runnable_processes" $runnable $QueueLimit "Windows processor queue crossed the activity threshold."
            }
            $queueAlerted = $true
        }
        else {
            $queueAlerted = $false
        }

        [void](Check-WindowsSecurityEvents -Since $LastSecurityScan)
        $LastSecurityScan = $now

        $temperatureDisplay = if ($temperatureValue -ne "") {
            "$temperatureValue°C"
        }
        else {
            "N/A"
        }

        Write-Host "[$timestamp] CPU: $cpu% | CPU Temp: $temperatureDisplay | RAM: $memory% | Disk free: $diskFree% | CPU queue: $extraValue | Network RX: $rxRate B/s | TX: $txRate B/s"

        $previousNetwork = $currentNetwork
        $previousTime = $now
    }
    catch {
        Write-Warning "Collection error: $($_.Exception.Message)"
    }

    Start-Sleep -Seconds $Interval
}
