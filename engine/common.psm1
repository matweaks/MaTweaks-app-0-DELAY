# 0DELAY - Common Module
# Shared utilities, registry helpers, system detection, backup/restore

$script:BackupDir = $null
$script:LogCallback = $null
$script:ProgressCallback = $null
$script:FortnitePath = $null
$script:IsNVIDIA = $false
$script:IsAdmin = $false
$script:TimerHandle = $null

function Initialize-Common {
    param(
        [string]$BackupDirectory,
        [scriptblock]$LogCB,
        [scriptblock]$ProgressCB
    )
    $script:BackupDir = $BackupDirectory
    $script:LogCallback = $LogCB
    $script:ProgressCallback = $ProgressCB
    $script:IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $script:IsNVIDIA = (Get-WmiObject Win32_VideoController | Where-Object { $_.Name -match "NVIDIA" }) -ne $null
    Ensure-BackupDir
    Detect-FortniteInstall
}

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "HH:mm:ss"
    $line = "[$timestamp] [$Level] $Message"
    if ($script:LogCallback) {
        & $script:LogCallback $line
    }
    Write-Host $line
}

function Update-Progress {
    param([int]$Percent, [string]$Status)
    if ($script:ProgressCallback) {
        & $script:ProgressCallback @{Percent=$Percent; Status=$Status}
    }
}

function Ensure-BackupDir {
    if (-not (Test-Path $script:BackupDir)) {
        New-Item -ItemType Directory -Path $script:BackupDir -Force | Out-Null
    }
}

# ===== REGISTRY HELPERS =====

function Backup-RegistryKey {
    param([string]$KeyPath, [string]$BackupName)
    Ensure-BackupDir
    $outFile = Join-Path $script:BackupDir "$BackupName.reg"
    $regPath = $KeyPath -replace ':', ''
    $result = reg export $regPath $outFile /y 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Log "Backup saved: $BackupName" "DEBUG"
        return $true
    }
    return $false
}

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        $Value,
        [string]$Type = "DWord",
        [string]$BackupName = $null
    )
    if (-not $script:IsAdmin -and $Path -match "^HKLM") {
        Write-Log "SKIPPED (admin required): $Name in $Path" "WARN"
        return $false
    }
    try {
        if ($BackupName) {
            Backup-RegistryKey -KeyPath $Path -BackupName $BackupName
        }
        $parent = Split-Path $Path -Parent
        if ($parent -and -not (Test-Path $parent)) {
            New-Item -Path $parent -Force | Out-Null
        }
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
        }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
        Write-Log "SET: $Path\$Name = $Value" "INFO"
        return $true
    } catch {
        Write-Log "FAILED to set $Name`: $_" "ERROR"
        return $false
    }
}

function Get-RegistryValue {
    param([string]$Path, [string]$Name, $Default = $null)
    try {
        $val = Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
        if ($val -and $val.$Name -ne $null) { return $val.$Name }
    } catch {}
    return $Default
}

function Remove-RegistryValue {
    param([string]$Path, [string]$Name, [string]$BackupName = $null)
    if (-not $script:IsAdmin -and $Path -match "^HKLM") { return $false }
    try {
        if ($BackupName) { Backup-RegistryKey -KeyPath $Path -BackupName $BackupName }
        Remove-ItemProperty -Path $Path -Name $Name -Force -ErrorAction SilentlyContinue
        Write-Log "REMOVED: $Path\$Name" "INFO"
        return $true
    } catch {
        return $false
    }
}

# ===== SYSTEM DETECTION =====

function Detect-FortniteInstall {
    $paths = @(
        "$env:ProgramFiles\Epic Games\Fortnite",
        "${env:ProgramFiles(x86)}\Epic Games\Fortnite",
        "$env:LOCALAPPDATA\FortniteGame",
        "D:\Games\Fortnite",
        "C:\Games\Fortnite",
        "E:\Games\Fortnite",
        "D:\Epic Games\Fortnite",
        "C:\Epic Games\Fortnite"
    )
    foreach ($p in $paths) {
        $exe = Join-Path $p "FortniteGame\Binaries\Win64\FortniteClient-Win64-Shipping.exe"
        if (Test-Path $exe) {
            $script:FortnitePath = $p
            Write-Log "Fortnite detected: $p" "INFO"
            return $p
        }
    }
    $locs = Get-ChildItem -Path "$env:ProgramFiles\Epic Games" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "Fortnite" }
    if ($locs) {
        $script:FortnitePath = $locs[0].FullName
        Write-Log "Fortnite detected: $($locs[0].FullName)" "INFO"
        return $locs[0].FullName
    }
    Write-Log "Fortnite not automatically detected" "WARN"
    return $null
}

function Get-NetAdapterName {
    $adapter = Get-NetAdapter -Physical | Where-Object { $_.Status -eq "Up" } | Select-Object -First 1
    if ($adapter) { return $adapter.Name }
    $adapter = Get-NetAdapter | Where-Object { $_.Status -eq "Up" } | Select-Object -First 1
    if ($adapter) { return $adapter.Name }
    return $null
}

function Get-NetAdapterObj {
    $name = Get-NetAdapterName
    if ($name) { return Get-NetAdapter -Name $name }
    return $null
}

# ===== GPU DETECTION =====

function Get-NVIDIAGPUDevice {
    $gpus = Get-PnpDevice | Where-Object { $_.Class -eq "Display" -and $_.FriendlyName -match "NVIDIA" -and $_.Status -eq "OK" }
    if (-not $gpus) {
        $gpus = Get-WmiObject Win32_VideoController | Where-Object { $_.Name -match "NVIDIA" }
    }
    return $gpus
}

function Get-NVIDIAInstanceID {
    $gpus = Get-PnpDevice | Where-Object { $_.Class -eq "Display" -and $_.FriendlyName -match "NVIDIA" -and $_.Status -eq "OK" }
    if ($gpus) {
        return ($gpus[0].InstanceId -split '\\')[1]
    }
    $gpus = Get-WmiObject Win32_VideoController | Where-Object { $_.Name -match "NVIDIA" }
    if ($gpus) {
        $id = $gpus[0].PNPDeviceID
        if ($id) { return ($id -split '\\')[1] }
    }
    return $null
}

function Get-GPUDevicePath {
    $instId = Get-NVIDIAInstanceID
    if ($instId) {
        return "HKLM:\SYSTEM\CurrentControlSet\Enum\PCI\$instId"
    }
    return $null
}

# ===== TIMER RESOLUTION =====

$timerCode = @"
using System;
using System.Runtime.InteropServices;
public class NtTimer {
    [DllImport("ntdll.dll", EntryPoint = "NtSetTimerResolution")]
    public static extern int NtSetTimerResolution(uint DesiredResolution, bool SetResolution, out uint CurrentResolution);
    [DllImport("ntdll.dll", EntryPoint = "NtQueryTimerResolution")]
    public static extern int NtQueryTimerResolution(out uint MinimumResolution, out uint MaximumResolution, out uint CurrentResolution);
}
"@

function Initialize-TimerAPI {
    try {
        if (-not ([System.AppDomain]::CurrentDomain.GetAssemblies() | Where-Object { $_.GetType('NtTimer') })) {
            Add-Type -TypeDefinition $timerCode -ErrorAction Stop 2>$null
        }
    } catch {
        try { Add-Type -TypeDefinition $timerCode -ErrorAction SilentlyContinue 2>$null } catch {}
    }
}

function Set-TimerResolution {
    param([uint32]$HundredNanoSec = 5000)
    Initialize-TimerAPI
    try {
        $current = [uint32]0
        $result = [NtTimer]::NtSetTimerResolution($HundredNanoSec, $true, [ref]$current)
        if ($result -eq 0) {
            $currentMs = [math]::Round($current / 10000.0, 2)
            Write-Log "Timer resolution set. Requested: $($HundredNanoSec/10000)ms, Actual: $currentMs ms" "INFO"
            return $true
        } else {
            Write-Log "NtSetTimerResolution returned: $result" "ERROR"
        }
    } catch {
        Write-Log "Timer API failed: $_" "ERROR"
    }
    return $false
}

function Get-CurrentTimerResolution {
    Initialize-TimerAPI
    try {
        $min = [uint32]0; $max = [uint32]0; $cur = [uint32]0
        [NtTimer]::NtQueryTimerResolution([ref]$min, [ref]$max, [ref]$cur) | Out-Null
        return @{
            Minimum = [math]::Round($min / 10000.0, 3)
            Maximum = [math]::Round($max / 10000.0, 3)
            Current = [math]::Round($cur / 10000.0, 3)
        }
    } catch {
        return @{Minimum=0; Maximum=0; Current=0}
    }
}

# ===== SERVICE HELPERS =====

function Set-ServiceState {
    param(
        [string]$ServiceName,
        [string]$Action, # "Stop", "Disable", "Enable", "Manual"
        [string]$BackupName = $null
    )
    if (-not $script:IsAdmin) {
        Write-Log "SKIPPED (admin required): $ServiceName $Action" "WARN"
        return $false
    }
    try {
        $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        if (-not $svc) {
            Write-Log "Service not found: $ServiceName" "WARN"
            return $false
        }
        if ($BackupName) {
            $backupData = @{
                Name = $ServiceName
                Status = $svc.Status.ToString()
                StartType = $svc.StartType.ToString()
            }
            $backupFile = Join-Path $script:BackupDir "$BackupName.json"
            $backupData | ConvertTo-Json | Set-Content -Path $backupFile -Force
        }
        switch ($Action) {
            "Stop" {
                if ($svc.Status -eq "Running") {
                    Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue
                    Write-Log "STOPPED service: $ServiceName" "INFO"
                }
            }
            "Disable" {
                Set-Service -Name $ServiceName -StartupType Disabled -ErrorAction SilentlyContinue
                if ($svc.Status -eq "Running") {
                    Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue
                }
                Write-Log "DISABLED service: $ServiceName" "INFO"
            }
            "Manual" {
                Set-Service -Name $ServiceName -StartupType Manual -ErrorAction SilentlyContinue
                Write-Log "Set MANUAL service: $ServiceName" "INFO"
            }
            "Enable" {
                Set-Service -Name $ServiceName -StartupType Automatic -ErrorAction SilentlyContinue
                Start-Service -Name $ServiceName -ErrorAction SilentlyContinue
                Write-Log "ENABLED service: $ServiceName" "INFO"
            }
        }
        return $true
    } catch {
        Write-Log "Service $ServiceName $Action failed: $_" "ERROR"
        return $false
    }
}

# ===== NETWORK HELPERS =====

function Invoke-NetSH {
    param([string]$Command)
    try {
        $result = cmd /c "netsh $Command" 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Log "netsh failed: $result" "WARN"
            return $false
        }
        Write-Log "netsh: $Command" "INFO"
        return $true
    } catch {
        Write-Log "netsh error: $_" "ERROR"
        return $false
    }
}

function Set-NetAdapterSetting {
    param(
        [string]$RegistryKeyword,
        [string]$Value,
        [string]$AdapterName = $null
    )
    if (-not $script:IsAdmin) {
        Write-Log "SKIPPED (admin): NIC setting $RegistryKeyword" "WARN"
        return $false
    }
    try {
        if (-not $AdapterName) { $AdapterName = Get-NetAdapterName }
        if (-not $AdapterName) {
            Write-Log "No active network adapter found" "WARN"
            return $false
        }
        Set-NetAdapterAdvancedProperty -Name $AdapterName -RegistryKeyword $RegistryKeyword -RegistryValue $Value -ErrorAction SilentlyContinue
        Write-Log "NIC: $AdapterName $RegistryKeyword = $Value" "INFO"
        return $true
    } catch {
        $dispName = $RegistryKeyword -replace '\*', ''
        try {
            Set-NetAdapterAdvancedProperty -Name $AdapterName -DisplayName $dispName -DisplayValue $Value -ErrorAction SilentlyContinue
            Write-Log "NIC (display): $AdapterName $dispName = $Value" "INFO"
            return $true
        } catch {
            Write-Log "NIC setting failed: $RegistryKeyword = $Value" "WARN"
            return $false
        }
    }
}

# ===== BCDEDIT HELPERS =====

function Invoke-BcdEdit {
    param([string]$Arguments)
    if (-not $script:IsAdmin) {
        Write-Log "SKIPPED (admin): bcdedit $Arguments" "WARN"
        return $false
    }
    try {
        $result = cmd /c "bcdedit $Arguments" 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Log "bcdedit failed: $result" "WARN"
            return $false
        }
        Write-Log "bcdedit: $Arguments" "INFO"
        return $true
    } catch {
        Write-Log "bcdedit error: $_" "ERROR"
        return $false
    }
}

# ===== VBS / HYPERVISOR DETECTION =====

function Test-VBSEnabled {
    try {
        $vbs = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "EnableVirtualizationBasedSecurity" -ErrorAction SilentlyContinue
        if ($vbs -and $vbs.EnableVirtualizationBasedSecurity -eq 1) { return $true }
        $hvci = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name "Enabled" -ErrorAction SilentlyContinue
        if ($hvci -and $hvci.Enabled -eq 1) { return $true }
    } catch {}
    return $false
}

function Test-MeltdownEnabled {
    try {
        $spec = Get-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "FeatureSettingsOverride" -ErrorAction SilentlyContinue
        if ($spec.FeatureSettingsOverride -eq 0) { return $true }
    } catch {}
    return $false
}

# ===== FEATURE TOGGLES =====

function Test-FortniteDetected {
    return ($script:FortnitePath -ne $null)
}

function Test-NVIDIADetected {
    return $script:IsNVIDIA
}

function Test-AdminPrivileges {
    return $script:IsAdmin
}

# ===== POWER CFG HELPERS =====

function Invoke-PowerCfg {
    param([string]$Arguments)
    if (-not $script:IsAdmin) {
        Write-Log "SKIPPED (admin): powercfg $Arguments" "WARN"
        return $false
    }
    try {
        $result = cmd /c "powercfg $Arguments" 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-Log "powercfg failed: $result" "WARN"
            return $false
        }
        Write-Log "powercfg: $Arguments" "INFO"
        return $true
    } catch {
        Write-Log "powercfg error: $_" "ERROR"
        return $false
    }
}

function Get-CurrentPowerPlan {
    $plan = powercfg /getactivescheme 2>&1
    if ($plan -match "([a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12})") {
        return $Matches[1]
    }
    return $null
}

# ===== DEFENDER HELPERS =====

function Add-DefenderExclusion {
    param([string]$Path, [string]$Type = "Path")
    if (-not $script:IsAdmin) {
        Write-Log "SKIPPED (admin): Defender exclusion $Path" "WARN"
        return $false
    }
    try {
        if ($Type -eq "Path") {
            Add-MpPreference -ExclusionPath $Path -ErrorAction SilentlyContinue
        } elseif ($Type -eq "Process") {
            Add-MpPreference -ExclusionProcess $Path -ErrorAction SilentlyContinue
        } elseif ($Type -eq "Extension") {
            Add-MpPreference -ExclusionExtension $Path -ErrorAction SilentlyContinue
        }
        Write-Log "Defender exclusion ($Type): $Path" "INFO"
        return $true
    } catch {
        Write-Log "Defender exclusion failed: $_" "ERROR"
        return $false
    }
}

# ===== MSI MODE HELPERS =====

function Get-DeviceInterruptPath {
    param([string]$DeviceInstanceID)
    $fullPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\PCI\$DeviceInstanceID\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties"
    return $fullPath
}

function Enable-MSIMode {
    param(
        [string]$DeviceInstanceID,
        [string]$DeviceName,
        [string]$BackupName = $null
    )
    if (-not $script:IsAdmin) {
        Write-Log "SKIPPED (admin): MSI mode $DeviceName" "WARN"
        return $false
    }
    if (-not $DeviceInstanceID) {
        Write-Log "No InstanceID for $DeviceName" "WARN"
        return $false
    }
    try {
        $path = Get-DeviceInterruptPath -DeviceInstanceID $DeviceInstanceID
        if ($BackupName) { Backup-RegistryKey -KeyPath $path -BackupName $BackupName }
        New-Item -Path $path -Force -ErrorAction SilentlyContinue | Out-Null
        Set-ItemProperty -Path $path -Name "MSISupported" -Value 1 -Type DWord -Force -ErrorAction SilentlyContinue
        Set-ItemProperty -Path $path -Name "MessageNumberLimit" -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
        Write-Log "MSI Mode ENABLED: $DeviceName" "INFO"
        return $true
    } catch {
        Write-Log "MSI Mode failed for $DeviceName`: $_" "WARN"
        return $false
    }
}

# ===== SYSTEM INFO =====

function Get-SystemInfo {
    $os = Get-WmiObject Win32_OperatingSystem
    $cpu = Get-WmiObject Win32_Processor | Select-Object -First 1
    $gpus = Get-WmiObject Win32_VideoController
    $gpu = $gpus | Where-Object { $_.Name -match "NVIDIA" } | Select-Object -First 1
    if (-not $gpu) { $gpu = $gpus[0] }
    $ram = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    
    return @{
        OS = $os.Caption
        Build = $os.Version
        CPU = $cpu.Name -replace '\s+', ' '
        Cores = $cpu.NumberOfCores
        Threads = $cpu.NumberOfLogicalProcessors
        GPU = $gpu.Name
        RAM_GB = $ram
        IsNVIDIA = $script:IsNVIDIA
        FortnitePath = $script:FortnitePath
        IsAdmin = $script:IsAdmin
        VBSEnabled = Test-VBSEnabled
        PowerPlan = Get-CurrentPowerPlan
    }
}

Write-Log "Common module loaded" "DEBUG"
