param([string]$Drive = $env:SystemDrive, [switch]$Temperature)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
if ($Drive -notmatch '^[A-Za-z]:$') { throw 'Invalid drive' }
$cpu = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
$os = Get-CimInstance Win32_OperatingSystem
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$Drive'"
if (!$cpu -or !$os -or !$disk -or !$disk.Size -or !$os.TotalVisibleMemorySize) { throw 'Required Windows counters or drive unavailable.' }
$queue = $null; $rx = $null; $tx = $null; $listeners = $null; $temp = $null; $source = 'unavailable'
try { $q = Get-CimInstance Win32_PerfFormattedData_PerfOS_System; if ($q) { $queue = [double]$q.ProcessorQueueLength } } catch {}
try { $net = @(Get-NetAdapterStatistics -ErrorAction Stop); if ($net.Count -gt 0) { $rx = [double](($net | Measure-Object ReceivedBytes -Sum).Sum); $tx = [double](($net | Measure-Object SentBytes -Sum).Sum) } } catch {}
try { $listeners = @([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners() | ForEach-Object { $_.ToString() } | Sort-Object -Unique) } catch {}
function Read-TempNumber($raw) {
  if ([string]$raw -match '-?\d+(?:[.,]\d+)?') { $n = [double]::Parse($Matches[0].Replace(',','.'), [Globalization.CultureInfo]::InvariantCulture); if ($n -ge 0 -and $n -le 125) { return $n } }
}
# LibreHardwareMonitor versions differ: some expose Type, others only a Temperatures group.
function Find-CpuTemps($node, [bool]$inCpu = $false, [bool]$inTemp = $false) {
  if ($null -eq $node) { return }
  $label = [string]$node.Text; $id = [string]$node.SensorId
  $inCpu = $inCpu -or ($id -match '/(intelcpu|amdcpu|cpu)/') -or ($label -match '(Intel.*(Core|Xeon|Pentium|Celeron)|AMD.*(Ryzen|EPYC|Athlon)|^CPU$)')
  $inTemp = $inTemp -or ($label -eq 'Temperatures') -or ($node.Type -eq 'Temperature') -or ($id -match '/temperature/')
  $preferred = $label -match '^(CPU Package|Core Max|CPU \(Tctl/Tdie\)|CPU \(Tdie\)|CPU Die \(average\)|CPU CCD\d+ \(Tdie\))$'
  if (($inTemp -or [string]$node.Value -match '°\s*C') -and ($inCpu -or $preferred)) {
    $v = Read-TempNumber $node.Value
    if ($null -ne $v) { [pscustomobject]@{Name=$label; Value=$v; Preferred=$preferred} }
  }
  foreach ($child in $node.Children) { Find-CpuTemps $child $inCpu $inTemp }
}
if ($Temperature) {
  try {
    $tree = Invoke-RestMethod -Uri 'http://127.0.0.1:8085/data.json' -TimeoutSec 2
    $candidates = @(Find-CpuTemps $tree)
    $preferred = @($candidates | Where-Object Preferred)
    if ($preferred.Count) { $temp = [double](($preferred | Measure-Object Value -Maximum).Maximum) }
    elseif ($candidates.Count) { $temp = [double](($candidates | Measure-Object Value -Maximum).Maximum) }
    if ($null -ne $temp) { $source = 'LibreHardwareMonitor HTTP' }
  } catch {}
  if ($null -eq $temp) {
    try {
      $sensors = @(Get-CimInstance -Namespace root/LibreHardwareMonitor -ClassName Sensor -ErrorAction Stop | Where-Object { $_.SensorType -eq 'Temperature' -and $_.Identifier -match '/(intelcpu|amdcpu|cpu)/temperature/' -and $null -ne $_.Value -and $_.Value -ge 0 -and $_.Value -le 125 })
      if ($sensors.Count) { $temp = [double](($sensors | Measure-Object Value -Maximum).Maximum); $source = 'LibreHardwareMonitor WMI' }
    } catch {}
  }
}
[ordered]@{ timestamp = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'); cpu_percent = [math]::Round([double]$cpu.PercentProcessorTime,2); mem_used_percent = [math]::Round(100*(1-[double]$os.FreePhysicalMemory/[double]$os.TotalVisibleMemorySize),2); disk_free_percent = [math]::Round(100*[double]$disk.FreeSpace/[double]$disk.Size,2); rx_total = $rx; tx_total = $tx; queue = $queue; temp_c = $temp; listeners = $listeners; drive = $Drive; system_root = $env:SystemRoot; temperature_source = $source } | ConvertTo-Json -Compress -Depth 5
