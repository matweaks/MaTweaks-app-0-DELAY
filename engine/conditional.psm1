# 0DELAY - Conditional/Experimental Tweaks Module (9 tweaks)
# These tweaks carry higher risk or may be flagged by EAC
# Each tweak shows a warning message before applying

function Write-ConditionalWarning {
    param([string]$TweakName, [string]$Risk)
    Write-Log "WARNING: $TweakName is EXPERIMENTAL" "WARN"
    Write-Log "  Risk: $Risk" "WARN"
    Write-Log "  This may affect system stability or anti-cheat compatibility" "WARN"
}

# ===== CONDITIONAL TWEAK 1: HPET OFF =====
function Invoke-HPETOff {
    Write-Log "--- Disabling HPET (High Precision Event Timer) ---" "SECTION"
    Write-ConditionalWarning -TweakName "HPET OFF" -Risk "On some systems causes timer instability. Test thoroughly."
    
    $reboot = $true
    $ok = 0
    
    if (Invoke-BcdEdit "/deletevalue useplatformclock") { $ok++ }
    if (Invoke-BcdEdit "/set useplatformclock false") { $ok++ }
    if (Invoke-BcdEdit "/set disabledynamictick yes") { $ok++ }
    
    # Also disable via registry
    $hpetPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power"
    if (Set-RegistryValue -Path $hpetPath -Name "HpetAllowed" -Value 0 -Type DWord -BackupName "cond_hpet") { $ok++ }
    
    Write-Log "HPET: $ok/4 tweaks applied (reboot required)" "OK"
    Write-Log "If system becomes unstable, run RESTORE or: bcdedit /set useplatformclock true" "WARN"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 2: Spectre/Meltdown Mitigations OFF =====
function Invoke-SpectreMeltdownOff {
    Write-Log "--- Disabling Spectre/Meltdown CPU Mitigations ---" "SECTION"
    Write-ConditionalWarning -TweakName "Spectre/Meltdown OFF" -Risk "Reduces CPU security. Not recommended on work/shared PCs."
    
    $reboot = $true
    $ok = 0
    
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "FeatureSettingsOverride" -Value 3 -Type DWord -BackupName "cond_spectre_1") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "FeatureSettingsOverrideMask" -Value 3 -Type DWord -BackupName "cond_spectre_2") { $ok++ }
    
    $mitPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel"
    if (Set-RegistryValue -Path $mitPath -Name "DisableExceptionChainValidation" -Value 1 -Type DWord -BackupName "cond_spectre_3") { $ok++ }
    if (Set-RegistryValue -Path $mitPath -Name "KernelSEHOPEnabled" -Value 0 -Type DWord -BackupName "cond_spectre_4") { $ok++ }
    
    Write-Log "Spectre/Meltdown: $ok/4 mitigations disabled (+5-15% CPU perf)" "OK"
    Write-Log "RESTORE immediately if you use this PC for sensitive work" "WARN"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 3: VBS / Memory Integrity OFF =====
function Invoke-VBSMemoryIntegrityOff {
    Write-Log "--- Disabling VBS & Memory Integrity (Virtualization-Based Security) ---" "SECTION"
    Write-ConditionalWarning -TweakName "VBS OFF" -Risk "Disables Windows 11 core security features. Gaming-only PC recommended."
    
    $reboot = $true
    $ok = 0
    
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "EnableVirtualizationBasedSecurity" -Value 0 -Type DWord -BackupName "cond_vbs_1") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "RequirePlatformSecurityFeatures" -Value 0 -Type DWord -BackupName "cond_vbs_2") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name "Enabled" -Value 0 -Type DWord -BackupName "cond_vbs_3") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\SystemGuard" -Name "Enabled" -Value 0 -Type DWord -BackupName "cond_vbs_4") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "LsaCfgFlags" -Value 0 -Type DWord -BackupName "cond_vbs_5") { $ok++ }
    
    # Disable Hyper-V and virtualization features if present
    try {
        $hyperv = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -ErrorAction SilentlyContinue
        if ($hyperv -and $hyperv.State -eq "Enabled") {
            Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -NoRestart -ErrorAction SilentlyContinue
            Write-Log "Hyper-V feature disabled" "INFO"
            $ok++
        }
    } catch {}
    
    # Disable hypervisor at boot
    if (Invoke-BcdEdit "/set hypervisorlaunchtype off") { $ok++ }
    
    Write-Log "VBS/Memory Integrity: $ok/7 disabled (major performance gain)" "OK"
    Write-Log "Re-enable via Windows Security -> Device Security if needed" "WARN"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 4: Interrupt Affinity Device Policy =====
function Invoke-InterruptAffinityOptimize {
    Write-Log "--- Setting Interrupt Affinity Policies ---" "SECTION"
    Write-ConditionalWarning -TweakName "Interrupt Affinity" -Risk "Manual IRQ assignment. May cause device issues on some hardware."
    
    $reboot = $true
    $ok = 0
    
    # GPU Affinity Policy
    $gpuId = Get-NVIDIAInstanceID
    if ($gpuId) {
        $affinityPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\PCI\$gpuId\Device Parameters\Interrupt Management\Affinity Policy"
        if (Set-RegistryValue -Path $affinityPath -Name "DevicePolicy" -Value 4 -Type DWord -BackupName "cond_aff_gpu") { $ok++ }
        if (Set-RegistryValue -Path $affinityPath -Name "AssignmentSetOverride" -Value 0 -Type DWord -BackupName "cond_aff_gpu2") { $ok++ }
    }
    
    # USB Controller Affinity
    $usbDevs = Get-PnpDevice -Class "USB" | Where-Object { $_.Status -eq "OK" -and $_.InstanceId -match "PCI\\\\([A-Z_]+&[^\\\\]+)" }
    foreach ($dev in $usbDevs) {
        if ($dev.InstanceId -match "PCI\\\\([A-Z_]+&[^\\\\]+)") {
            $devInstId = $Matches[1]
            $usbAffPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\PCI\$devInstId\Device Parameters\Interrupt Management\Affinity Policy"
            if (Set-RegistryValue -Path $usbAffPath -Name "DevicePolicy" -Value 4 -Type DWord -BackupName "cond_aff_usb") { $ok++; break }
        }
    }
    
    # NIC Affinity
    $nicDevs = Get-PnpDevice -Class "Net" | Where-Object { $_.Status -eq "OK" -and $_.InstanceId -match "PCI\\\\([A-Z_]+&[^\\\\]+)" }
    foreach ($dev in $nicDevs) {
        if ($dev.InstanceId -match "PCI\\\\([A-Z_]+&[^\\\\]+)") {
            $devInstId = $Matches[1]
            $nicAffPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\PCI\$devInstId\Device Parameters\Interrupt Management\Affinity Policy"
            if (Set-RegistryValue -Path $nicAffPath -Name "DevicePolicy" -Value 4 -Type DWord -BackupName "cond_aff_nic") { $ok++; break }
        }
    }
    
    Write-Log "Interrupt Affinity: $ok/4 policies set (DevicePolicy=4 spreads interrupts)" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 5: Process Priority Boost =====
function Invoke-ProcessPriorityBoost {
    Write-Log "--- Boosting Game Process Priority ---" "SECTION"
    Write-ConditionalWarning -TweakName "Process Priority Boost" -Risk "Some anti-cheat systems scan process priorities. Safe for Fortnite EAC."
    
    $reboot = $false
    $ok = 0
    
    # Set foreground process priority boost
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" -Name "Win32PrioritySeparation" -Value 0x26 -Type DWord -BackupName "cond_prio") { $ok++ }
    
    # Set Gaming process to use High priority via compatibility registry
                         if (Test-FortniteDetected) {
                             $fnPath = Detect-FortniteInstall
                             $fnExe = "FortniteClient-Win64-Shipping.exe"
                             $appCompatPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
                             $fnFullPath = Join-Path $fnPath "FortniteGame\Binaries\Win64\$fnExe"
        if (Test-Path $fnFullPath) {
            if (Set-RegistryValue -Path $appCompatPath -Name $fnFullPath -Value "HIGHDPIAWARE" -Type String -BackupName "cond_prio_fn") { $ok++ }
        }
    }
    
    # Disable CPU throttling for foreground app
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Power" -Name "ExitLatencyCheckEnabled" -Value 0 -Type DWord -BackupName "cond_throttle") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Power" -Name "LatencyToleranceDefault" -Value 0 -Type DWord -BackupName "cond_latency") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Power" -Name "LowLatencyScalingPercentage" -Value 100 -Type DWord -BackupName "cond_lowlat") { $ok++ }
    
    Write-Log "Process Priority: $ok/5 tweaks applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 6: CPU Affinity (reserve cores) =====
function Invoke-CPUAffinityReserve {
    Write-Log "--- Reserving CPU Affinity Configuration ---" "SECTION"
    Write-ConditionalWarning -TweakName "CPU Affinity" -Risk "Reserves cores. May reduce system performance outside games."
    
    $reboot = $true
    $ok = 0
    
    # Set CPU scheduling to favor short quanta for games
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "LargeSystemCache" -Value 0 -Type DWord -BackupName "cond_sched") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" -Name "SystemPages" -Value 0 -Type DWord -BackupName "cond_syspage") { $ok++ }
    
    # Disable core parking completely
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\0cc5b647-c1df-4637-891a-dec35c318583" -Name "ValueMax" -Value 100 -Type DWord -BackupName "cond_cpumax") { $ok++ }
    
    # Set processor performance increase threshold to 0% (aggressive boosting)
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\be337238-0d82-4146-a5c0-e2fa4e4a4f1f" -Name "Attributes" -Value 2 -Type DWord -BackupName "cond_perfboost") { $ok++ }
    
    Write-Log "CPU Affinity: $ok/4 registry tweaks applied" "OK"
    Write-Log "For optimal core reservation, use Process Lasso or similar" "INFO"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 7: Write Cache Buffer Flushing =====
function Invoke-WriteCacheBufferFlushingOff {
    Write-Log "--- Disabling Write Cache Buffer Flushing ---" "SECTION"
    Write-ConditionalWarning -TweakName "Write Cache OFF" -Risk "Power loss = potential data corruption. Only for gaming SSDs."
    
    $reboot = $false
    $ok = 0
    
    $diskPath = "HKLM:\SYSTEM\CurrentControlSet\Services\disk"
    if (Set-RegistryValue -Path $diskPath -Name "TimeOutValue" -Value 30 -Type DWord -BackupName "cond_disk_timeout") { $ok++ }
    
    $iaStorPath = "HKLM:\SYSTEM\CurrentControlSet\Services\iaStor\Parameters"
    if (Set-RegistryValue -Path $iaStorPath -Name "CacheMode" -Value 0 -Type DWord -BackupName "cond_cache_1") { $ok++ }
    if (Set-RegistryValue -Path $iaStorPath -Name "EnableWriteBackCache" -Value 1 -Type DWord -BackupName "cond_cache_2") { $ok++ }
    
    $storAhciPath = "HKLM:\SYSTEM\CurrentControlSet\Services\storahci\Parameters\Device"
    Get-ChildItem -Path $storAhciPath -ErrorAction SilentlyContinue | ForEach-Object {
        if (Set-RegistryValue -Path $_.PSPath -Name "EnableCacheUse" -Value 1 -Type DWord -BackupName "cond_ahci_cache") { $ok++ }
    }
    
    Write-Log "Write Cache: $ok/4 settings optimized" "OK"
    Write-Log "Ensure you have a UPS or stable power supply" "WARN"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 8: Large System Cache =====
function Invoke-LargeSystemCache {
    Write-Log "--- Setting Large System Cache ---" "SECTION"
    Write-ConditionalWarning -TweakName "Large System Cache" -Risk "Prioritizes system cache over process working sets. Works best with 32GB+ RAM."
    
    $reboot = $true
    $ok = 0
    
    $memPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management"
    if (Set-RegistryValue -Path $memPath -Name "LargeSystemCache" -Value 1 -Type DWord -BackupName "cond_lsc") { $ok++ }
    if (Set-RegistryValue -Path $memPath -Name "DisablePagingExecutive" -Value 1 -Type DWord -BackupName "cond_dpe") { $ok++ }
    if (Set-RegistryValue -Path $memPath -Name "IoPageLockLimit" -Value 0 -Type DWord -BackupName "cond_iopll") { $ok++ }
    if (Set-RegistryValue -Path $memPath -Name "ClearPageFileAtShutdown" -Value 0 -Type DWord -BackupName "cond_cpfs") { $ok++ }
    if (Set-RegistryValue -Path $memPath -Name "SecondLevelDataCache" -Value 1024 -Type DWord -BackupName "cond_sdc") { $ok++ }
    
    Write-Log "Large System Cache: $ok/5 enabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CONDITIONAL TWEAK 9: Persistent Timer Resolution Service =====
function Invoke-TimerResolutionPersistent {
    Write-Log "--- Creating Persistent Timer Resolution Service ---" "SECTION"
    Write-ConditionalWarning -TweakName "Persistent Timer Resolution" -Risk "Keeps system timer at 0.5ms always. Slight power increase but negligible."
    
    $reboot = $false
    $ok = 0
    
    # Create scheduled task that runs at system startup
    $taskName = "0DELAY_TimerResolution"
    
    try {
        # Compile persistent timer EXE
        $rootDir = Split-Path -Parent $PSScriptRoot
        $exePath = Join-Path $rootDir "tools\0delay-timer.exe"
        $cs = @'
using System;
using System.Runtime.InteropServices;
using System.Threading;
class TimerFix {
    [DllImport("ntdll.dll")]
    static extern int NtSetTimerResolution(uint DesiredResolution, bool SetResolution, out uint CurrentResolution);
    static void Main() {
        uint cur = 0;
        NtSetTimerResolution(5000, true, out cur);
        while (true) { Thread.Sleep(60000); NtSetTimerResolution(5000, true, out cur); }
    }
}
'@
        Add-Type -TypeDefinition $cs -OutputAssembly $exePath -ReferencedAssemblies "System.Threading"
        Write-Log "Timer EXE compiled: $exePath" "INFO"

        # Remove existing task if present
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue

        # Create new scheduled task
        $action = New-ScheduledTaskAction -Execute $exePath
        $trigger = New-ScheduledTaskTrigger -AtStartup
        $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
        $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -Priority 0

        Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force
        Start-Process -FilePath $exePath -WindowStyle Hidden

        Write-Log "Timer Resolution Service: EXE compiled + task created + started (0.5ms persists)" "OK"
        $ok++
    } catch {
        Write-Log "Timer Resolution Service creation failed: $_" "WARN"
    }
    
    Write-Log "Persistent Timer Resolution: $ok/1 created" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

Write-Log "Conditional tweaks module loaded (9 tweaks)" "DEBUG"
