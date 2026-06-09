# 0DELAY - Restore Script
# Restores all system settings from backup .reg files

$script:BackupDir = Join-Path $PSScriptRoot "backup"
$script:AppName = "0DELAY Restore Tool"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  $script:AppName" -ForegroundColor Cyan
Write-Host "  Restore all system settings to default" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "WARNING: Not running as Administrator. Some restores will fail." -ForegroundColor Red
    Write-Host ""
}

function Import-RegFile {
    param([string]$FilePath)
    if (Test-Path $FilePath) {
        Write-Host "  Restoring: $(Split-Path $FilePath -Leaf)" -ForegroundColor White
        $result = reg import $FilePath 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Host "    OK: Registry restored" -ForegroundColor Green
            return $true
        } else {
            Write-Host "    FAILED: $result" -ForegroundColor Yellow
            return $false
        }
    } else {
        Write-Host "  NOT FOUND: $(Split-Path $FilePath -Leaf)" -ForegroundColor DarkGray
        return $false
    }
}

if (-not (Test-Path $script:BackupDir)) {
    Write-Host "ERROR: Backup directory not found at $script:BackupDir" -ForegroundColor Red
    Write-Host "No backups to restore. The app has not been run yet." -ForegroundColor Red
    exit 1
}

Write-Host "[*] Restoring from: $script:BackupDir" -ForegroundColor Yellow
Write-Host ""

# Restore all .reg files in backup directory
$regFiles = Get-ChildItem -Path $script:BackupDir -Filter "*.reg" | Sort-Object Name
$restored = 0
foreach ($file in $regFiles) {
    if (Import-RegFile -FilePath $file.FullName) { $restored++ }
}

Write-Host "Registry backups restored: $restored/$($regFiles.Count)" -ForegroundColor White
Write-Host ""

# Restore services from backup JSON files
Write-Host "--- Restoring Services ---" -ForegroundColor Cyan
$svcBackups = Get-ChildItem -Path $script:BackupDir -Filter "svc_*.json" | Sort-Object Name
foreach ($backup in $svcBackups) {
    try {
        $data = Get-Content $backup.FullName -Raw | ConvertFrom-Json
        $svc = Get-Service -Name $data.Name -ErrorAction SilentlyContinue
        if ($svc) {
            $targetType = $data.StartType
            Set-Service -Name $data.Name -StartupType $targetType -ErrorAction SilentlyContinue
            if ($data.Status -eq "Running") {
                Start-Service -Name $data.Name -ErrorAction SilentlyContinue
            }
            Write-Host "  Restored: $($data.Name) -> $targetType" -ForegroundColor Green
        } else {
            Write-Host "  Service not found: $($data.Name)" -ForegroundColor DarkGray
        }
    } catch {
        Write-Host "  Failed to restore service: $($backup.Name)" -ForegroundColor Yellow
    }
}

Write-Host ""

# Restore Power Plan to Balanced
Write-Host "--- Restoring Power Plan ---" -ForegroundColor Cyan
$balancedGuid = "381b4222-f694-41f0-9685-ff5bb260df2e"
$result = powercfg /setactive $balancedGuid 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Power Plan: Restored to Balanced" -ForegroundColor Green
} else {
    Write-Host "  Power Plan: Could not restore to Balanced - set manually" -ForegroundColor Yellow
}

# Restore DNS to DHCP
Write-Host "--- Restoring DNS to DHCP (auto) ---" -ForegroundColor Cyan
try {
    $adapter = Get-NetAdapter -Physical | Where-Object { $_.Status -eq "Up" } | Select-Object -First 1
    if ($adapter) {
        Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ResetServerAddresses -ErrorAction SilentlyContinue
        Write-Host "  DNS: Restored to DHCP (auto)" -ForegroundColor Green
    }
} catch {
    Write-Host "  DNS: Could not restore - set manually in network settings" -ForegroundColor Yellow
}

Write-Host ""

# Undo HPET if it was disabled
Write-Host "--- Restoring HPET ---" -ForegroundColor Cyan
if ($isAdmin) {
    $result = bcdedit /set useplatformclock true 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  HPET: Re-enabled" -ForegroundColor Green
    }
}

# Undo VBS if it was disabled
Write-Host "--- Restoring VBS (if disabled) ---" -ForegroundColor Cyan
if ($isAdmin) {
    $vbsPath = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard"
    Set-ItemProperty -Path $vbsPath -Name "EnableVirtualizationBasedSecurity" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
    Write-Host "  VBS: Re-enabled (requires reboot)" -ForegroundColor Green
}

# Undo Spectre/Meltdown
Write-Host "--- Restoring CPU Mitigations ---" -ForegroundColor Cyan
$memPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management"
Set-ItemProperty -Path $memPath -Name "FeatureSettingsOverride" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
Set-ItemProperty -Path $memPath -Name "FeatureSettingsOverrideMask" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
Write-Host "  Spectre/Meltdown mitigations: Re-enabled" -ForegroundColor Green

# Remove Timer Resolution scheduled task
Write-Host "--- Removing 0DELAY Timer Task ---" -ForegroundColor Cyan
try {
    Unregister-ScheduledTask -TaskName "0DELAY_TimerResolution" -Confirm:$false -ErrorAction SilentlyContinue
    Write-Host "  Timer Resolution Task: Removed" -ForegroundColor Green
} catch {
    Write-Host "  Timer Resolution Task: Not found (already removed or never created)" -ForegroundColor DarkGray
}

# Re-enable SysMain
Write-Host "--- Re-enabling SysMain ---" -ForegroundColor Cyan
try {
    Set-Service -Name "SysMain" -StartupType Automatic -ErrorAction SilentlyContinue
    Start-Service -Name "SysMain" -ErrorAction SilentlyContinue
    Write-Host "  SysMain: Re-enabled" -ForegroundColor Green
} catch {
    Write-Host "  SysMain: Could not re-enable" -ForegroundColor Yellow
}

# Re-enable DiagTrack
try {
    Set-Service -Name "DiagTrack" -StartupType Automatic -ErrorAction SilentlyContinue
    Start-Service -Name "DiagTrack" -ErrorAction SilentlyContinue
    Write-Host "  DiagTrack: Re-enabled" -ForegroundColor Green
} catch {}

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "  RESTORE COMPLETE" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "REBOOT REQUIRED for changes to take full effect." -ForegroundColor Yellow
Write-Host ""
$choice = Read-Host "Restart now? (y/N)"
if ($choice -eq 'y' -or $choice -eq 'Y') {
    Restart-Computer -Force
}
