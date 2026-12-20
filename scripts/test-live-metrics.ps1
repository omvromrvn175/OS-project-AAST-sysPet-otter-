param(
    [ValidateSet('CPU', 'Memory', 'Disk', 'Network', 'All')]
    [string]$Metric = 'CPU',
    [ValidateRange(12, 30)]
    [int]$Seconds = 15
)

$ErrorActionPreference = 'Stop'

function Test-CpuLoad {
    if (-not ('SysPetLiveCpuLoad' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Threading;
public static class SysPetLiveCpuLoad {
    private static volatile bool stopping;
    private static Thread[] threads;
    private static long result;
    private static void Work() {
        ulong value = 123456789;
        while (!stopping) {
            for (int i = 0; i < 10000; i++) value = unchecked(value * 6364136223846793005UL + 1);
        }
        Interlocked.Exchange(ref result, unchecked((long)value));
    }
    public static void Start(int count) {
        stopping = false;
        threads = new Thread[count];
        for (int i = 0; i < count; i++) {
            threads[i] = new Thread(Work);
            threads[i].IsBackground = true;
            threads[i].Start();
        }
    }
    public static void Stop() {
        stopping = true;
        if (threads != null) foreach (Thread thread in threads) if (thread != null && thread.IsAlive) thread.Join(1000);
    }
}
'@
    }
    $count = [Environment]::ProcessorCount
    Write-Host "Using $count CPU threads for $Seconds seconds."
    try {
        [SysPetLiveCpuLoad]::Start($count)
        Start-Sleep -Seconds $Seconds
    } finally {
        [SysPetLiveCpuLoad]::Stop()
    }
}

function Test-MemoryLoad {
    $os = Get-CimInstance Win32_OperatingSystem
    if ([double]$os.FreePhysicalMemory * 1KB -lt 768MB) {
        throw 'Memory test skipped because less than 768 MB is available.'
    }
    $size = 256MB
    $memory = [IntPtr]::Zero
    try {
        $memory = [Runtime.InteropServices.Marshal]::AllocHGlobal($size)
        for ($offset = 0; $offset -lt $size; $offset += 4096) {
            [Runtime.InteropServices.Marshal]::WriteByte($memory, $offset, 1)
        }
        Write-Host "Holding 256 MB of memory for $Seconds seconds."
        Start-Sleep -Seconds $Seconds
    } finally {
        if ($memory -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::FreeHGlobal($memory) }
    }
}

function Test-DiskSpace {
    $tempPath = [IO.Path]::GetTempPath()
    $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($tempPath))
    if ($drive.AvailableFreeSpace -lt 1GB) { throw 'Disk test skipped because the temporary drive has less than 1 GB free.' }
    $path = Join-Path $tempPath ("syspet-test-" + [Guid]::NewGuid().ToString('N') + '.tmp')
    $options = [IO.FileOptions]::DeleteOnClose -bor [IO.FileOptions]::WriteThrough
    $stream = $null
    try {
        $stream = [IO.FileStream]::new($path, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 1MB, $options)
        $buffer = [byte[]]::new(1MB)
        for ($i = 0; $i -lt 32; $i++) { $stream.Write($buffer, 0, $buffer.Length) }
        $stream.Flush($true)
        Write-Host "Holding a 32 MB temporary file on $($drive.Name) for $Seconds seconds."
        Start-Sleep -Seconds $Seconds
    } finally {
        if ($null -ne $stream) { $stream.Dispose() }
    }
}

function Test-NetworkReading {
    Write-Host "Monitoring adapter counters for $Seconds seconds. Start a normal download in your browser now."
    $previous = Get-NetAdapterStatistics -ErrorAction Stop
    $previousRx = [double](($previous | Measure-Object ReceivedBytes -Sum).Sum)
    $previousTx = [double](($previous | Measure-Object SentBytes -Sum).Sum)
    for ($elapsed = 0; $elapsed -lt $Seconds; $elapsed += 3) {
        Start-Sleep -Seconds 3
        $current = Get-NetAdapterStatistics -ErrorAction Stop
        $rx = [double](($current | Measure-Object ReceivedBytes -Sum).Sum)
        $tx = [double](($current | Measure-Object SentBytes -Sum).Sum)
        Write-Host ("RX {0:N0} B/s | TX {1:N0} B/s" -f ([math]::Max(0, ($rx - $previousRx) / 3)), ([math]::Max(0, ($tx - $previousTx) / 3)))
        $previousRx = $rx; $previousTx = $tx
    }
}

$metrics = if ($Metric -eq 'All') { @('CPU', 'Memory', 'Disk', 'Network') } else { @($Metric) }
foreach ($item in $metrics) {
    Write-Host "Testing $item. Watch http://localhost:8083 for the next sample." -ForegroundColor Cyan
    switch ($item) {
        'CPU' { Test-CpuLoad }
        'Memory' { Test-MemoryLoad }
        'Disk' { Test-DiskSpace }
        'Network' { Test-NetworkReading }
    }
    Write-Host "$item check finished."
}
