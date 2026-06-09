# 0DELAY - Benchmark Script
# Measures DPC latency, ISR times, and system responsiveness
param(
    [int]$DurationSec = 10,
    [switch]$PreOptimize,
    [switch]$PostOptimize
)

$appName = "0DELAY Benchmark"
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  $appName" -ForegroundColor Cyan
Write-Host "  DPC Latency & System Responsiveness Test" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$modulePath = Join-Path $PSScriptRoot "engine\common.psm1"
if (Test-Path $modulePath) {
    Import-Module $modulePath -Force
    Initialize-Common -BackupDirectory (Join-Path $PSScriptRoot "backup")
} else {
    Write-Warning "Common module not found. Running basic benchmark only."
}

Write-Host "[*] Benchmark duration: $DurationSec seconds" -ForegroundColor Yellow
Write-Host "[*] Collecting system latency metrics..." -ForegroundColor Yellow
Write-Host ""

# ===== TIMER RESOLUTION CHECK =====
Write-Host "--- Timer Resolution ---" -ForegroundColor Cyan
if (Test-Path $modulePath) {
    $timer = Get-CurrentTimerResolution
    Write-Host "  Minimum:     $($timer.Minimum) ms" -ForegroundColor White
    Write-Host "  Maximum:     $($timer.Maximum) ms" -ForegroundColor White
    Write-Host "  Current:     $($timer.Current) ms" -ForegroundColor White
    if ($timer.Current -gt 1.0) {
        Write-Host "  STATUS:  POOR (>1ms) - 0.5ms recommended for gaming" -ForegroundColor Red
    } elseif ($timer.Current -gt 0.5) {
        Write-Host "  STATUS:  OK (0.5-1.0ms) - 0.5ms is optimal" -ForegroundColor Yellow
    } else {
        Write-Host "  STATUS:  OPTIMAL (<=0.5ms)" -ForegroundColor Green
    }
} else {
    Write-Host "  Cannot query timer resolution (module not found)" -ForegroundColor Red
}
Write-Host ""

# ===== DPC LATENCY MEASUREMENT =====
Write-Host "--- DPC Latency ---" -ForegroundColor Cyan

$dpcSamples = @()
$isrSamples = @()

try {
    $counters = @(
        "\DPC Queue(*)\Time (us)",
        "\DPC Queue(*)\Total Time (us)"
    )
    foreach ($c in $counters) {
        $dpcCounter = Get-Counter -Counter $c -SampleInterval 1 -MaxSamples 3 -ErrorAction SilentlyContinue 2>&1 | Out-Null
        $dpcCounter = Get-Counter -Counter $c -ErrorAction SilentlyContinue
        if ($dpcCounter -and $dpcCounter.CounterSamples) {
            foreach ($s in $dpcCounter.CounterSamples) {
                if ($s.CookedValue -gt 0) { $dpcSamples += $s.CookedValue }
            }
        }
        if ($dpcSamples.Count -gt 0) { break }
    }
    
    if ($dpcSamples.Count -gt 0) {
        $avgDpc = [math]::Round(($dpcSamples | Measure-Object -Average).Average, 2)
        $maxDpc = [math]::Round(($dpcSamples | Measure-Object -Maximum).Maximum, 2)
        Write-Host "  DPC Avg:  $avgDpc us" -ForegroundColor White
        Write-Host "  DPC Max:  $maxDpc us" -ForegroundColor White
        if ($maxDpc -gt 500) {
            Write-Host "  STATUS:   POOR (>500us DPC spike)" -ForegroundColor Red
        } elseif ($maxDpc -gt 200) {
            Write-Host "  STATUS:   ACCEPTABLE (200-500us)" -ForegroundColor Yellow
        } else {
            Write-Host "  STATUS:   GOOD (<200us)" -ForegroundColor Green
        }
    } else {
        Write-Host "  (DPC counters not available - run as admin for full metrics)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  DPC counters not accessible" -ForegroundColor Yellow
}

try {
    $isrCounter = Get-Counter "\Processor Information(_Total)\% Interrupt Time" -ErrorAction SilentlyContinue
    if (-not $isrCounter) {
        $isrCounter = Get-Counter "\Processor(_Total)\% Interrupt Time" -ErrorAction SilentlyContinue
    }
    if ($isrCounter -and $isrCounter.CounterSamples) {
        $val = $isrCounter.CounterSamples[0].CookedValue
        if ($val -gt 0) {
            $totalISR = [math]::Round($val, 2)
            Write-Host "  ISR:      $totalISR % CPU" -ForegroundColor White
            if ($totalISR -gt 5) {
                Write-Host "  STATUS:   HIGH interrupt load (>5%)" -ForegroundColor Yellow
            } else {
                Write-Host "  STATUS:   NORMAL" -ForegroundColor Green
            }
        }
    }
} catch {
    Write-Host "  ISR counters not accessible" -ForegroundColor Yellow
}
Write-Host ""

# ===== HIGH-RESOLUTION TIMER JITTER TEST =====
Write-Host "--- Timer Jitter (High-Resolution Stopwatch) ---" -ForegroundColor Cyan

$jitterSamples = @()
$targetMs = 1.0
$startTime = Get-Date
$endTime = $startTime.AddSeconds($DurationSec)
$samples = 0

$sw = New-Object System.Diagnostics.Stopwatch

while ((Get-Date) -lt $endTime -and $samples -lt 1000) {
    $sw.Restart()
    [System.Threading.Thread]::Sleep([int]$targetMs)
    $sw.Stop()
    $actualMs = $sw.Elapsed.TotalMilliseconds
    $jitter = $actualMs - $targetMs
    $jitterSamples += $jitter
    $samples++
}

if ($jitterSamples.Count -gt 0) {
    $avgJitter = [math]::Round(($jitterSamples | Measure-Object -Average).Average, 3)
    $maxJitter = [math]::Round(($jitterSamples | Measure-Object -Maximum).Maximum, 3)
    Write-Host "  Samples:      $samples" -ForegroundColor White
    Write-Host "  Avg Jitter:   $avgJitter ms" -ForegroundColor White
    Write-Host "  Max Jitter:   $maxJitter ms" -ForegroundColor White
    
    if ($maxJitter -gt 5.0) {
        Write-Host "  STATUS:  POOR - severe jitter (>5ms)" -ForegroundColor Red
    } elseif ($maxJitter -gt 2.0) {
        Write-Host "  STATUS:  FAIR - moderate jitter (2-5ms)" -ForegroundColor Yellow
    } elseif ($maxJitter -gt 1.0) {
        Write-Host "  STATUS:  GOOD - low jitter (1-2ms)" -ForegroundColor Green
    } else {
        Write-Host "  STATUS:  EXCELLENT - minimal jitter (<1ms)" -ForegroundColor Green
    }
}
Write-Host ""

# ===== SYSTEM INFO =====
Write-Host "--- System Info ---" -ForegroundColor Cyan
$cpu = Get-WmiObject Win32_Processor | Select-Object -First 1
$os = Get-WmiObject Win32_OperatingSystem
$ram = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)

Write-Host "  OS:          $($os.Caption) (Build $($os.Version))" -ForegroundColor White
Write-Host "  CPU:         $($cpu.Name -replace '\s+', ' ')" -ForegroundColor White
Write-Host "  Cores:       $($cpu.NumberOfCores) physical / $($cpu.NumberOfLogicalProcessors) logical" -ForegroundColor White
Write-Host "  RAM:         $ram GB" -ForegroundColor White
Write-Host ""

$gpu = Get-WmiObject Win32_VideoController | Where-Object { $_.Name -match "NVIDIA|AMD|Intel" } | Select-Object -First 1
if ($gpu) {
    Write-Host "  GPU:         $($gpu.Name)" -ForegroundColor White
    Write-Host "  VRAM:        $([math]::Round($gpu.AdapterRAM/1GB, 1)) GB" -ForegroundColor White
}
Write-Host ""

# ===== POWER PLAN CHECK =====
Write-Host "--- Power Configuration ---" -ForegroundColor Cyan
$pp = powercfg /getactivescheme 2>&1
if ($pp -match "Ultimate Performance") {
    Write-Host "  Power Plan:  Ultimate Performance ($($Matches[0]))" -ForegroundColor Green
} elseif ($pp -match "High performance") {
    Write-Host "  Power Plan:  High Performance" -ForegroundColor Yellow
} else {
    Write-Host "  Power Plan:  $pp" -ForegroundColor Red
    Write-Host "  RECOMMEND:   Switch to Ultimate Performance for gaming" -ForegroundColor Yellow
}

# Check VBS status
$vbs = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "EnableVirtualizationBasedSecurity" -ErrorAction SilentlyContinue
if ($vbs -and $vbs.EnableVirtualizationBasedSecurity -eq 1) {
    Write-Host "  VBS:         ENABLED  (reduces gaming performance)" -ForegroundColor Red
} else {
    Write-Host "  VBS:         DISABLED" -ForegroundColor Green
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Benchmark Complete" -ForegroundColor Cyan
Write-Host "  Run 0DELAY optimize, reboot, then re-benchmark" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
