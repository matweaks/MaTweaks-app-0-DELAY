# 0DELAY - Safe Tweaks Module (EAC Compatible - 40 tweaks)
# Requires common.psm1

# ===== INPUT LAG REDUCTION (5 tweaks) =====

function Invoke-MouseAccelerationDisable {
    Write-Log "--- Disabling Mouse Acceleration ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Set-RegistryValue -Path "HKCU:\Control Panel\Mouse" -Name "MouseSpeed" -Value "0" -Type String -BackupName "mouse_accel") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold1" -Value "0" -Type String -BackupName "mouse_accel_2") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Control Panel\Mouse" -Name "MouseThreshold2" -Value "0" -Type String -BackupName "mouse_accel_3") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Control Panel\Mouse" -Name "MouseSensitivity" -Value "10" -Type String -BackupName "mouse_sens") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Control Panel\Mouse" -Name "SmoothMouseXCurve" -Value ([byte[]]@(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary -BackupName "mouse_curve") { $ok++
    }
    
    Write-Log "Mouse acceleration: $ok/5 tweaks applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-TimerResolution {
    Write-Log "--- Setting Timer Resolution to 0.5ms ---" "SECTION"
    $reboot = $false
    $ok = 0
    if (Set-TimerResolution -HundredNanoSec 5000) { $ok++ }
    Write-Log "Timer resolution: $ok/1 applied (runtime only, need service for persistent)" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-GameBarDisable {
    Write-Log "--- Disabling Game Bar & Game DVR ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_Enabled" -Value 0 -Type DWord -BackupName "gamebar_1") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_FSEBehaviorMode" -Value 2 -Type DWord -BackupName "gamebar_2") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_HonorUserFSEBehaviorMode" -Value 1 -Type DWord -BackupName "gamebar_3") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_DXGIHonorFSEWindowsCompatible" -Value 1 -Type DWord -BackupName "gamebar_4") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_EFSEFeatureFlags" -Value 0 -Type DWord -BackupName "gamebar_5") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR" -Name "AppCaptureEnabled" -Value 0 -Type DWord -BackupName "gamebar_6") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR" -Name "AudioCaptureEnabled" -Value 0 -Type DWord -BackupName "gamebar_7") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR" -Name "AllowGameDVR" -Value 0 -Type DWord -BackupName "gamebar_8") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Software\Microsoft\GameBar" -Name "ShowStartup" -Value 0 -Type DWord -BackupName "gamebar_9") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Software\Microsoft\GameBar" -Name "AllowAutoGameMode" -Value 0 -Type DWord -BackupName "gamebar_10") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Software\Microsoft\GameBar" -Name "AutoGameModeEnabled" -Value 0 -Type DWord -BackupName "gamebar_11") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Software\Microsoft\GameBar" -Name "UseNexusForGameBarEnabled" -Value 0 -Type DWord -BackupName "gamebar_12") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Holographic" -Name "FirstRunSucceeded" -Value 0 -Type DWord -BackupName "gamebar_13") { $ok++ }
    
    Write-Log "Game Bar/DVR: $ok/13 tweaks applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-FullscreenOptimizationsOff {
    Write-Log "--- Disabling Fullscreen Optimizations ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_FSEBehaviorMode" -Value 2 -Type DWord -BackupName "fso_1") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_HonorUserFSEBehaviorMode" -Value 1 -Type DWord -BackupName "fso_2") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_DXGIHonorFSEWindowsCompatible" -Value 1 -Type DWord -BackupName "fso_3") { $ok++ }
    
    Write-Log "Fullscreen optimizations: $ok/3 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-KeyboardOptimize {
    Write-Log "--- Optimizing Keyboard Response ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Set-RegistryValue -Path "HKCU:\Control Panel\Keyboard" -Name "KeyboardDelay" -Value "0" -Type String -BackupName "kb_delay") { $ok++ }
    if (Set-RegistryValue -Path "HKCU:\Control Panel\Keyboard" -Name "KeyboardSpeed" -Value "31" -Type String -BackupName "kb_speed") { $ok++ }
    
    Write-Log "Keyboard response: $ok/2 optimized" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== GPU NVIDIA OPTIMIZATION (6 tweaks) =====

function Invoke-NVIDIAPowerMaxPerf {
    Write-Log "--- NVIDIA: Maximum Power Performance ---" "SECTION"
    $reboot = $true
    $ok = 0
    if (-not (Test-NVIDIADetected)) {
        Write-Log "NVIDIA GPU not detected - skipping" "WARN"
        return @{RebootRequired=$false; Applied=0}
    }
    
    $nvPaths = @(
        "HKLM:\SOFTWARE\NVIDIA Corporation\Global\NVTweak",
        "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0000\NVTweak"
    )
    
    foreach ($nvpath in $nvPaths) {
        if (Set-RegistryValue -Path $nvpath -Name "PowerMizerEnable" -Value 0 -Type DWord -BackupName "nv_pm_$($nvPaths.IndexOf($nvpath))") { $ok++ }
        if (Set-RegistryValue -Path $nvpath -Name "PowerMizerLevel" -Value 1 -Type DWord -BackupName "nv_pml") { $ok++ }
        if (Set-RegistryValue -Path $nvpath -Name "PowerMizerDefault" -Value 1 -Type DWord -BackupName "nv_pmd") { $ok++ }
    }
    
    # Disable power monitoring
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0000" -Name "RMDisablePowerMonitoring" -Value 1 -Type DWord -BackupName "nv_pmon") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0000" -Name "RMEnablePowerSaving" -Value 0 -Type DWord -BackupName "nv_psave") { $ok++ }
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0000" -Name "EnableDynamicPstate" -Value 0 -Type DWord -BackupName "nv_dynps") { $ok++ }
    
    Write-Log "NVIDIA Power: $ok tweaks applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-NVIDIAUltraLowLatency {
    Write-Log "--- NVIDIA: Ultra Low Latency Mode ---" "SECTION"
    $reboot = $true
    $ok = 0
    if (-not (Test-NVIDIADetected)) { return @{RebootRequired=$false; Applied=0} }
    
    $nvpath = "HKLM:\SOFTWARE\NVIDIA Corporation\Global\NVTweak"
    if (Set-RegistryValue -Path $nvpath -Name "MaxNumOfFrames" -Value 0 -Type DWord -BackupName "nv_null_1") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "LatencyControl" -Value 1 -Type DWord -BackupName "nv_null_2") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "UltraLowLatency" -Value 1 -Type DWord -BackupName "nv_null_3") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "ReflexMode" -Value 3 -Type DWord -BackupName "nv_null_4") { $ok++ }
    
    Write-Log "NVIDIA Ultra Low Latency: $ok tweaks applied" "OK"
    Write-Log "NVIDIA Reflex: Supported by Fortnite natively - enable in-game settings" "INFO"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-NVIDIAMaxPrerenderedFrames {
    Write-Log "--- NVIDIA: Max Pre-Rendered Frames = 1 ---" "SECTION"
    $reboot = $true
    $ok = 0
    if (-not (Test-NVIDIADetected)) { return @{RebootRequired=$false; Applied=0} }
    
    $nvpath = "HKLM:\SOFTWARE\NVIDIA Corporation\Global\NVTweak"
    if (Set-RegistryValue -Path $nvpath -Name "MaxPrerenderedFrames" -Value 1 -Type DWord -BackupName "nv_mpf_1") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "MaximumPreRenderedFrames" -Value 1 -Type DWord -BackupName "nv_mpf_2") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "MaxFrameLatency" -Value 1 -Type DWord -BackupName "nv_mpf_3") { $ok++ }
    
    Write-Log "NVIDIA Max Pre-Rendered Frames: $ok tweaks set" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-NVIDIAVSyncOff {
    Write-Log "--- NVIDIA: Global V-Sync OFF ---" "SECTION"
    $reboot = $true
    $ok = 0
    if (-not (Test-NVIDIADetected)) { return @{RebootRequired=$false; Applied=0} }
    
    $nvpath = "HKLM:\SOFTWARE\NVIDIA Corporation\Global\NVTweak"
    if (Set-RegistryValue -Path $nvpath -Name "VSyncToggleControl" -Value 0 -Type DWord -BackupName "nv_vsync_1") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "VerticalSync" -Value 0 -Type DWord -BackupName "nv_vsync_2") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "SyncToVBlank" -Value 0 -Type DWord -BackupName "nv_vsync_3") { $ok++ }
    
    Write-Log "NVIDIA V-Sync: $ok tweaks set to OFF" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-NVIDIAShaderCacheBoost {
    Write-Log "--- NVIDIA: Shader Cache Unlimited ---" "SECTION"
    $reboot = $true
    $ok = 0
    if (-not (Test-NVIDIADetected)) { return @{RebootRequired=$false; Applied=0} }
    
    $nvpath = "HKLM:\SOFTWARE\NVIDIA Corporation\Global\NVTweak"
    if (Set-RegistryValue -Path $nvpath -Name "ShaderCacheSize" -Value 100 -Type DWord -BackupName "nv_shader_1") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "ShaderCacheDriver" -Value 1 -Type DWord -BackupName "nv_shader_2") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "ShaderCacheEnabled" -Value 1 -Type DWord -BackupName "nv_shader_3") { $ok++ }
    if (Set-RegistryValue -Path $nvpath -Name "ShaderCacheMode" -Value 1 -Type DWord -BackupName "nv_shader_4") { $ok++ }
    
    Write-Log "NVIDIA Shader Cache: $ok tweaks applied (100GB)" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== CPU OPTIMIZATION (5 tweaks) =====

function Invoke-UltimatePowerPlan {
    Write-Log "--- Setting Ultimate Performance Power Plan ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    # Ultimate Performance GUID: e9a42b02-d5df-448d-aa00-03f14749eb61
    $ultimateGuid = "e9a42b02-d5df-448d-aa00-03f14749eb61"
    $currentPlan = Get-CurrentPowerPlan
    
    if ($currentPlan -ne $ultimateGuid) {
        $plans = powercfg /l 2>&1
        if ($plans -match $ultimateGuid) {
            if (Invoke-PowerCfg "-setactive $ultimateGuid") { $ok++ }
        } else {
            if (Invoke-PowerCfg "-duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61") {
                if (Invoke-PowerCfg "-setactive $ultimateGuid") { $ok++ }
            }
        }
    } else {
        Write-Log "Ultimate Performance plan already active" "INFO"
        $ok++
    }
    
    Write-Log "Power Plan: $ok/1 applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-CoreParkingOff {
    Write-Log "--- Disabling Core Parking ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $parkPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00"
    if (Set-RegistryValue -Path $parkPath -Name "Attributes" -Value 2 -Type DWord -BackupName "core_park_attr") { $ok++ }
    
    $minPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\0cc5b647-c1df-4637-891a-dec35c318583"
    if (Set-RegistryValue -Path $minPath -Name "Attributes" -Value 0 -Type DWord -BackupName "core_park_min") { $ok++ }
    
    $maxPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\ea062031-0e34-4ff1-9b6d-eb1059334028"
    if (Set-RegistryValue -Path $maxPath -Name "Attributes" -Value 0 -Type DWord -BackupName "core_park_max") { $ok++ }
    
    # Set min processor state to 100% and max to 100% via powercfg
    if (Invoke-PowerCfg "-setacvalueindex scheme_current sub_processor 0cc5b647-c1df-4637-891a-dec35c318583 100") { $ok++ }
    if (Invoke-PowerCfg "-setacvalueindex scheme_current sub_processor bc5038f7-23e0-4960-96da-33abaf5935ec 100") { $ok++ }
    if (Invoke-PowerCfg "-setactive scheme_current") { $ok++ }
    
    Write-Log "Core parking: $ok/6 tweaks applied" "OK"
    return @{RebootRequired=$false; Applied=$ok}
}

function Invoke-CStatesOff {
    Write-Log "--- Disabling CPU C-States ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Invoke-PowerCfg "-setacvalueindex scheme_current sub_sleep 5d76a2ca-e8c0-402f-a133-2158492d58ad 0") { $ok++ }
    if (Invoke-PowerCfg "-setacvalueindex scheme_current sub_sleep bd3b718a-0680-4d9d-8ab2-e9d6e6dc3a38 0") { $ok++ }
    
    $c1Path = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00\d8742dcb-3e6a-4b3c-b3fe-374623cdcf06"
    if (Set-RegistryValue -Path $c1Path -Name "Attributes" -Value 0 -Type DWord -BackupName "cstate_unhide") { $ok++ }
    
    if (Invoke-PowerCfg "-setacvalueindex scheme_current sub_processor d8742dcb-3e6a-4b3c-b3fe-374623cdcf06 0") { $ok++ }
    if (Invoke-PowerCfg "-setactive scheme_current") { $ok++ }
    
    Write-Log "C-States: $ok/5 tweaks applied" "OK"
    return @{RebootRequired=$false; Applied=$ok}
}

function Invoke-Win32PrioritySeparation {
    Write-Log "--- Setting Win32PrioritySeparation (Foreground Boost) ---" "SECTION"
    $reboot = $true
    $ok = 0
    
    if (Set-RegistryValue -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" -Name "Win32PrioritySeparation" -Value 0x2A -Type DWord -BackupName "priority_sep") { $ok++ }
    
    Write-Log "Win32PrioritySeparation: 0x2A (max foreground boost + long quantum)" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-PowerThrottlingOff {
    Write-Log "--- Disabling Power Throttling ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $pwrThrottle = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling"
    if (Set-RegistryValue -Path $pwrThrottle -Name "PowerThrottlingOff" -Value 1 -Type DWord -BackupName "pwrthrottle") { $ok++ }
    
    Write-Log "Power Throttling: $ok/1 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== NETWORK OPTIMIZATION (11 tweaks) =====

function Invoke-NagleDisable {
    Write-Log "--- Disabling Nagle's Algorithm (TCPNoDelay) ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $tcpPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
    if (Set-RegistryValue -Path $tcpPath -Name "TCPNoDelay" -Value 1 -Type DWord -BackupName "nagle_1") { $ok++ }
    if (Set-RegistryValue -Path $tcpPath -Name "TCPAckFrequency" -Value 1 -Type DWord -BackupName "nagle_2") { $ok++ }
    if (Set-RegistryValue -Path $tcpPath -Name "TcpDelAckTicks" -Value 0 -Type DWord -BackupName "nagle_3") { $ok++ }
    
    $nicPath = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces"
    Get-ChildItem -Path $nicPath -ErrorAction SilentlyContinue | ForEach-Object {
        if (Set-RegistryValue -Path $_.PSPath -Name "TcpAckFrequency" -Value 1 -Type DWord -BackupName "nagle_nic_1") { $ok++ }
        if (Set-RegistryValue -Path $_.PSPath -Name "TCPNoDelay" -Value 1 -Type DWord -BackupName "nagle_nic_2") { $ok++ }
        if (Set-RegistryValue -Path $_.PSPath -Name "TcpDelAckTicks" -Value 0 -Type DWord -BackupName "nagle_nic_3") { $ok++ }
    }
    
    Write-Log "Nagle's Algorithm: disabled ($ok tweaks)" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-NetworkThrottling {
    Write-Log "--- Disabling Network Throttling ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $multPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
    if (Set-RegistryValue -Path $multPath -Name "NetworkThrottlingIndex" -Value 0xFFFFFFFF -Type DWord -BackupName "net_throttle") { $ok++ }
    if (Set-RegistryValue -Path $multPath -Name "SystemResponsiveness" -Value 0 -Type DWord -BackupName "sys_resp") { $ok++ }
    if (Set-RegistryValue -Path $multPath -Name "NoLazyMode" -Value 1 -Type DWord -BackupName "no_lazy") { $ok++ }
    
    Write-Log "Network Throttling: $ok/3 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-TCPOptimizations {
    Write-Log "--- TCP Global Optimizations ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Invoke-NetSH "int tcp set global timestamps=disabled") { $ok++ }
    if (Invoke-NetSH "int tcp set global autotuninglevel=normal") { $ok++ }
    if (Invoke-NetSH "int tcp set global rss=enabled") { $ok++ }
    if (Invoke-NetSH "int tcp set global chimney=disabled") { $ok++ }
    if (Invoke-NetSH "int tcp set global netdma=disabled") { $ok++ }
    if (Invoke-NetSH "int tcp set heuristics disabled") { $ok++ }
    if (Invoke-NetSH "int tcp set supplemental custom congestionprovider=ctcp") { $ok++ }
    if (Invoke-NetSH "int tcp set global dca=enabled") { $ok++ }
    if (Invoke-NetSH "int tcp set global initialRto=2000") { $ok++ }
    if (Invoke-NetSH "int tcp set global nonsackrttresiliency=disabled") { $ok++ }
    
    Write-Log "TCP Optimizations: $ok/10 applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-DNSSetCloudflare {
    Write-Log "--- Setting DNS to Cloudflare (1.1.1.1) + Google (8.8.8.8) ---" "SECTION"
    $reboot = $false
    $ok = 0
    if (-not (Test-AdminPrivileges)) { return @{RebootRequired=$false; Applied=0} }
    
    try {
        $adapter = Get-NetAdapter -Physical | Where-Object { $_.Status -eq "Up" } | Select-Object -First 1
        if ($adapter) {
            $idx = $adapter.ifIndex
            Set-DnsClientServerAddress -InterfaceIndex $idx -ServerAddresses @("1.1.1.1", "8.8.8.8", "1.0.0.1") -ErrorAction SilentlyContinue
            Write-Log "DNS: Set to 1.1.1.1 (primary), 8.8.8.8 (secondary), 1.0.0.1 (tertiary)" "OK"
            $ok++
        }
    } catch {
        Write-Log "DNS change failed: $_" "WARN"
    }
    
    Write-Log "DNS: $ok/1 set" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-RSSOptimize {
    Write-Log "--- Optimizing RSS (Receive Side Scaling) ---" "SECTION"
    $reboot = $false
    $ok = 0
    if (-not (Test-AdminPrivileges)) { return @{RebootRequired=$false; Applied=0} }
    
    try {
        $adapter = Get-NetAdapter -Physical | Where-Object { $_.Status -eq "Up" }
        if ($adapter) {
            $name = $adapter.Name
            $cpuCores = (Get-WmiObject Win32_Processor).NumberOfLogicalProcessors
            Set-NetAdapterRss -Name $name -Enabled $true -MaxProcessors $cpuCores -MaxRssProcesses $cpuCores -NumberOfReceiveQueues 8 -BaseProcessorGroup 0 -ErrorAction SilentlyContinue
            Write-Log "RSS: Enabled on $name ($cpuCores queues)" "OK"
            $ok++
            
            Set-NetAdapterRss -Name $name -LoadBalancingAlgorithm ClosestProcessor -ErrorAction SilentlyContinue
            Write-Log "RSS: Load balancing set to ClosestProcessor" "OK"
            $ok++
        }
    } catch {
        Write-Log "RSS optimization failed: $_" "WARN"
    }
    
    Write-Log "RSS: $ok/2 optimized" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-NICAdvancedSettings {
    Write-Log "--- NIC Advanced Settings Optimization ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $nicSettings = @(
        @{Keyword="*InterruptModeration"; Value="Disabled"},
        @{Keyword="*EEE"; Value="Disabled"},
        @{Keyword="*GreenEthernet"; Value="Disabled"},
        @{Keyword="*FlowControl"; Value="Disabled"},
        @{Keyword="*Lso"; Value="Disabled"},
        @{Keyword="*LsoV2IPv4"; Value="Disabled"},
        @{Keyword="*LsoV2IPv6"; Value="Disabled"},
        @{Keyword="*TsoIPv4"; Value="Disabled"},
        @{Keyword="*TsoIPv6"; Value="Disabled"},
        @{Keyword="*PriorityVLANTag"; Value="Disabled"},
        @{Keyword="*RSS"; Value="Enabled"},
        @{Keyword="*RSSProfile"; Value="ClosestProcessor"},
        @{Keyword="*PacketCoalescing"; Value="Disabled"},
        @{Keyword="*RscIPv4"; Value="Disabled"},
        @{Keyword="*RscIPv6"; Value="Disabled"},
        @{Keyword="*WakeOnMagicPacket"; Value="Disabled"},
        @{Keyword="*WakeOnPattern"; Value="Disabled"},
        @{Keyword="*WakeOnLan"; Value="Disabled"},
        @{Keyword="*JumboPacket"; Value="Disabled"},
        @{Keyword="*IPChecksumOffloadIPv4"; Value="Enabled"},
        @{Keyword="*UDPChecksumOffloadIPv4"; Value="Enabled"},
        @{Keyword="*UDPChecksumOffloadIPv6"; Value="Enabled"},
        @{Keyword="*MaxRssProcessors"; Value="8"}
    )
    
    foreach ($setting in $nicSettings) {
        if (Set-NetAdapterSetting -RegistryKeyword $setting.Keyword -Value $setting.Value) {
            $ok++
        }
    }
    
    Write-Log "NIC Advanced Settings: $ok/$($nicSettings.Count) applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

# ===== SYSTEM OPTIMIZATION (13 tweaks) =====

function Invoke-VisualEffectsOff {
    Write-Log "--- Disabling Visual Effects for Best Performance ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $visPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"
    if (Set-RegistryValue -Path $visPath -Name "VisualFXSetting" -Value 2 -Type DWord -BackupName "vis_fx") { $ok++ }
    
    $sysPerfPath = "HKCU:\Control Panel\Desktop"
    if (Set-RegistryValue -Path $sysPerfPath -Name "DragFullWindows" -Value "0" -Type String -BackupName "vis_drag") { $ok++ }
    if (Set-RegistryValue -Path $sysPerfPath -Name "FontSmoothing" -Value "0" -Type String -BackupName "vis_font") { $ok++ }
    
    $userPrefMask = [byte[]]@(0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)
    if (Set-RegistryValue -Path $sysPerfPath -Name "UserPreferencesMask" -Value $userPrefMask -Type Binary -BackupName "vis_upm") { $ok++ }
    
    $advPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    if (Set-RegistryValue -Path $advPath -Name "TaskbarAnimations" -Value 0 -Type DWord -BackupName "vis_tb") { $ok++ }
    if (Set-RegistryValue -Path $advPath -Name "ListviewAlphaSelect" -Value 0 -Type DWord -BackupName "vis_list") { $ok++ }
    if (Set-RegistryValue -Path $advPath -Name "IconsOnly" -Value 0 -Type DWord -BackupName "vis_icons") { $ok++ }
    if (Set-RegistryValue -Path $advPath -Name "ShowTypeOverlay" -Value 0 -Type DWord -BackupName "vis_overlay") { $ok++ }
    
    $accessPath = "HKCU:\Control Panel\Accessibility"
    if (Set-RegistryValue -Path $accessPath -Name "DynamicScrollbars" -Value 0 -Type DWord -BackupName "vis_scroll") { $ok++ }
    
    Write-Log "Visual effects: $ok/9 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-TransparencyOff {
    Write-Log "--- Disabling Transparency Effects ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $persPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    if (Set-RegistryValue -Path $persPath -Name "EnableTransparency" -Value 0 -Type DWord -BackupName "transp_1") { $ok++ }
    if (Set-RegistryValue -Path $persPath -Name "ColorPrevalence" -Value 0 -Type DWord -BackupName "transp_2") { $ok++ }
    if (Set-RegistryValue -Path $persPath -Name "AppsUseLightTheme" -Value 0 -Type DWord -BackupName "transp_3") { $ok++ }
    if (Set-RegistryValue -Path $persPath -Name "SystemUsesLightTheme" -Value 0 -Type DWord -BackupName "transp_4") { $ok++ }
    
    Write-Log "Transparency: $ok/4 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-MSIModeGPU {
    Write-Log "--- MSI Mode: GPU ---" "SECTION"
    $reboot = $true
    $ok = 0
    
    $instId = Get-NVIDIAInstanceID
    if ($instId) {
        if (Enable-MSIMode -DeviceInstanceID $instId -DeviceName "NVIDIA GPU" -BackupName "msi_gpu") { $ok++ }
    }
    
    Write-Log "MSI Mode GPU: $ok/1 enabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-MSIModeUSB {
    Write-Log "--- MSI Mode: USB Controllers ---" "SECTION"
    $reboot = $true
    $ok = 0
    
    $usbDevs = Get-PnpDevice | Where-Object { $_.Class -eq "USB" -and $_.FriendlyName -match "Host Controller|Hub|Root|Controller|xHCI|eXtensible" -and $_.Status -eq "OK" }
    if (-not $usbDevs) {
        $usbDevs = Get-PnpDevice -Class "USB" | Where-Object { $_.Status -eq "OK" -and $_.InstanceId -match "PCI\\" }
    }
    
    foreach ($dev in $usbDevs) {
        $instId = $dev.InstanceId
        if ($instId -match "PCI\\\\([A-Z_]+&[^\\\\]+)") {
            $devInstId = $Matches[1]
            if (Enable-MSIMode -DeviceInstanceID $devInstId -DeviceName $dev.FriendlyName -BackupName "msi_usb_$($devInstId.Substring(0, [Math]::Min(10, $devInstId.Length)))") {
                $ok++
            }
        }
    }
    
    Write-Log "MSI Mode USB: $ok controllers enabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-MSIModeNIC {
    Write-Log "--- MSI Mode: Network Adapter ---" "SECTION"
    $reboot = $true
    $ok = 0
    
    $nicDevs = Get-PnpDevice -Class "Net" | Where-Object { $_.Status -eq "OK" -and $_.InstanceId -match "PCI\\" }
    foreach ($dev in $nicDevs) {
        $instId = $dev.InstanceId
        if ($instId -match "PCI\\\\([A-Z_]+&[^\\\\]+)") {
            $devInstId = $Matches[1]
            if (Enable-MSIMode -DeviceInstanceID $devInstId -DeviceName $dev.FriendlyName -BackupName "msi_nic") {
                $ok++
                break
            }
        }
    }
    
    Write-Log "MSI Mode NIC: $ok/1 enabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-USBSelectiveSuspendOff {
    Write-Log "--- Disabling USB Selective Suspend ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $usbPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\2a737441-1930-4402-8d77-b2bebba308a3\48e6b7a6-50f5-4782-a5d4-53bb8f07e226"
    if (Set-RegistryValue -Path $usbPath -Name "Attributes" -Value 2 -Type DWord -BackupName "usb_ss_en") { $ok++ }
    
    if (Invoke-PowerCfg "-setacvalueindex scheme_current sub_usb 2a737441-1930-4402-8d77-b2bebba308a3 0") { $ok++ }
    if (Invoke-PowerCfg "-setdcvalueindex scheme_current sub_usb 2a737441-1930-4402-8d77-b2bebba308a3 0") { $ok++ }
    if (Invoke-PowerCfg "-setactive scheme_current") { $ok++ }
    
    $usbDevPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\USB"
    Get-ChildItem -Path $usbDevPath -Recurse -Depth 2 -ErrorAction SilentlyContinue | Where-Object {
        $_.PSIsContainer -and (Test-Path (Join-Path $_.PSPath "Device Parameters"))
    } | ForEach-Object {
        $devParamPath = Join-Path $_.PSPath "Device Parameters"
        Set-RegistryValue -Path $devParamPath -Name "EnhancedPowerManagementEnabled" -Value 0 -Type DWord -BackupName "usb_pm" | Out-Null
    }
    
    Write-Log "USB Selective Suspend: $ok/4 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-HAGSOn {
    Write-Log "--- Enabling Hardware Accelerated GPU Scheduling ---" "SECTION"
    $reboot = $true
    $ok = 0
    
    $hagsPath = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"
    if (Set-RegistryValue -Path $hagsPath -Name "HwSchMode" -Value 2 -Type DWord -BackupName "hags_1") { $ok++ }
    
    $d3dPath = "HKLM:\SOFTWARE\Microsoft\DirectX"
    if (Set-RegistryValue -Path $d3dPath -Name "GraphicsDriver" -Value 1 -Type DWord -BackupName "hags_2") { $ok++ }
    
    Write-Log "HAGS: $ok/2 enabled (reboot required)" "OK"
    Write-Log "Note: Test HAGS ON vs OFF for Fortnite - results vary by system" "INFO"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-MPODisable {
    Write-Log "--- Disabling MPO (Multi-Plane Overlay) ---" "SECTION"
    $reboot = $true
    $ok = 0
    
    $mpoPath = "HKLM:\SOFTWARE\Microsoft\Windows\Dwm"
    if (Set-RegistryValue -Path $mpoPath -Name "OverlayTestMode" -Value 5 -Type DWord -BackupName "mpo_1") { $ok++ }
    if (Set-RegistryValue -Path $mpoPath -Name "ForceDisableOverlay" -Value 1 -Type DWord -BackupName "mpo_2") { $ok++ }
    if (Set-RegistryValue -Path $mpoPath -Name "EnableMPO" -Value 0 -Type DWord -BackupName "mpo_3") { $ok++ }
    
    Write-Log "MPO: $ok/3 disabled (reduces DWM composition latency by 1 frame)" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-DefenderExclusions {
    Write-Log "--- Adding Defender Exclusions for Gaming ---" "SECTION"
    $reboot = $false
    $ok = 0
    
                         $excludePaths = @()
                         $fnPath = Detect-FortniteInstall
                         if ($fnPath) {
                             $excludePaths += $fnPath
                         }
    
    $excludePaths += @(
        "$env:ProgramFiles\Epic Games",
        "${env:ProgramFiles(x86)}\Epic Games",
        "$env:ProgramFiles\Steam",
        "${env:ProgramFiles(x86)}\Steam",
        "$env:SystemDrive\Games",
        "D:\Games",
        "C:\Games",
        "E:\Games"
    )
    
    foreach ($p in $excludePaths) {
        if (Test-Path $p) {
            if (Add-DefenderExclusion -Path $p -Type "Path") { $ok++ }
        }
    }
    
    $excludeExts = @(".pak", ".utoc", ".ucas", ".uasset", ".umap", ".vpk", ".wad")
    foreach ($ext in $excludeExts) {
        if (Add-DefenderExclusion -Path $ext -Type "Extension") { $ok++ }
    }
    
    $excludeProcs = @("FortniteClient-Win64-Shipping.exe", "FortniteLauncher.exe", "EpicGamesLauncher.exe")
    foreach ($proc in $excludeProcs) {
        if (Add-DefenderExclusion -Path $proc -Type "Process") { $ok++ }
    }
    
    Write-Log "Defender Exclusions: $ok added" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-SysMainDisable {
    Write-Log "--- Disabling SysMain (Superfetch/Prefetch) ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Set-ServiceState -ServiceName "SysMain" -Action "Disable" -BackupName "svc_sysmain") { $ok++ }
    
    $prefetchPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters"
    if (Set-RegistryValue -Path $prefetchPath -Name "EnablePrefetcher" -Value 0 -Type DWord -BackupName "prefetch") { $ok++ }
    if (Set-RegistryValue -Path $prefetchPath -Name "EnableSuperfetch" -Value 0 -Type DWord -BackupName "superfetch") { $ok++ }
    
    Write-Log "SysMain/Superfetch: $ok/3 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-SearchIndexingDisable {
    Write-Log "--- Disabling Windows Search Indexing ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    if (Set-ServiceState -ServiceName "WSearch" -Action "Stop" -BackupName "svc_wsearch") { $ok++ }
    if (Set-ServiceState -ServiceName "WSearchIdxPi" -Action "Stop" -BackupName "svc_wsearch2") { $ok++ }
    
    Write-Log "Search Indexing: $ok/2 stopped (restore from Restore tab when needed)" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-TelemetryDisable {
    Write-Log "--- Disabling Telemetry & Diagnostic Tracking ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $telePath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
    if (Set-RegistryValue -Path $telePath -Name "AllowTelemetry" -Value 0 -Type DWord -BackupName "telemetry_1") { $ok++ }
    if (Set-RegistryValue -Path $telePath -Name "AllowDeviceNameInTelemetry" -Value 0 -Type DWord -BackupName "telemetry_2") { $ok++ }
    if (Set-RegistryValue -Path $telePath -Name "DoNotShowLevels" -Value 1 -Type DWord -BackupName "telemetry_3") { $ok++ }
    if (Set-RegistryValue -Path $telePath -Name "MaxTelemetryAllowed" -Value 0 -Type DWord -BackupName "telemetry_4") { $ok++ }
    
    $diagPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection"
    if (Set-RegistryValue -Path $diagPath -Name "AllowTelemetry" -Value 0 -Type DWord -BackupName "telemetry_5") { $ok++ }
    
    if (Set-ServiceState -ServiceName "DiagTrack" -Action "Disable" -BackupName "svc_diagtrack") { $ok++ }
    if (Set-ServiceState -ServiceName "dmwappushservice" -Action "Disable" -BackupName "svc_dmwappush") { $ok++ }
    
    $wifiPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-WiFiNetworkManager/Operational"
    if (Set-RegistryValue -Path $wifiPath -Name "Enabled" -Value 0 -Type DWord -BackupName "telemetry_wifi") { $ok++ }
    
    Write-Log "Telemetry: $ok/8 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-BackgroundAppsDisable {
    Write-Log "--- Disabling Background Apps ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $bgPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy"
    if (Set-RegistryValue -Path $bgPath -Name "LetAppsRunInBackground" -Value 2 -Type DWord -BackupName "bgapps_1") { $ok++ }
    
    $bgUserPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications"
    if (Set-RegistryValue -Path $bgUserPath -Name "GlobalUserDisabled" -Value 1 -Type DWord -BackupName "bgapps_2") { $ok++ }
    
    $bgSearchPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"
    if (Set-RegistryValue -Path $bgSearchPath -Name "BackgroundAppSearchStartPermissionCheck" -Value 0 -Type DWord -BackupName "bgapps_3") { $ok++ }
    if (Set-RegistryValue -Path $bgSearchPath -Name "BingSearchEnabled" -Value 0 -Type DWord -BackupName "bgapps_4") { $ok++ }
    
    Write-Log "Background Apps: $ok/4 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-MSIModeNVMe {
    Write-Log "--- MSI Mode: NVMe SSD ---" "SECTION"
    $reboot = $true
    $ok = 0
    
    $nvmeDevs = Get-PnpDevice -Class "SCSIAdapter" | Where-Object { $_.Status -eq "OK" -and $_.FriendlyName -match "NVMe|NVM Express" -and $_.InstanceId -match "PCI\\" }
    foreach ($dev in $nvmeDevs) {
        $instId = $dev.InstanceId
        if ($instId -match "PCI\\\\([A-Z_]+&[^\\\\]+)") {
            $devInstId = $Matches[1]
            if (Enable-MSIMode -DeviceInstanceID $devInstId -DeviceName $dev.FriendlyName -BackupName "msi_nvme") { $ok++; break }
        }
    }
    
    Write-Log "MSI Mode NVMe: $ok/1 enabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-DisableDWMAnimations {
    Write-Log "--- Disabling DWM Animations ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $dwmPath = "HKCU:\Software\Microsoft\Windows\DWM"
    if (Set-RegistryValue -Path $dwmPath -Name "EnableAeroPeek" -Value 0 -Type DWord -BackupName "dwm_peek") { $ok++ }
    if (Set-RegistryValue -Path $dwmPath -Name "AlwaysHibernateThumbnails" -Value 0 -Type DWord -BackupName "dwm_thumb") { $ok++ }
    if (Set-RegistryValue -Path $dwmPath -Name "Composition" -Value 0 -Type DWord -BackupName "dwm_comp") { $ok++ }
    if (Set-RegistryValue -Path $dwmPath -Name "ColorizationOpaqueBlend" -Value 1 -Type DWord -BackupName "dwm_color") { $ok++ }
    
    $animPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    if (Set-RegistryValue -Path $animPath -Name "TaskbarAnimations" -Value 0 -Type DWord -BackupName "dwm_anim") { $ok++ }
    
    $menuPath = "HKCU:\Control Panel\Desktop\WindowMetrics"
    if (Set-RegistryValue -Path $menuPath -Name "MinAnimate" -Value "0" -Type String -BackupName "dwm_menu") { $ok++ }
    
    Write-Log "DWM Animations: $ok/6 disabled" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

function Invoke-ControllerForceFeedbackOff {
    Write-Log "--- Disabling Controller Force Feedback ---" "SECTION"
    $reboot = $false
    $ok = 0
    
    $joyPath = "HKCU:\System\CurrentControlSet\Control\MediaProperties\PrivateProperties\Joystick\OEM"
    Get-ChildItem -Path $joyPath -ErrorAction SilentlyContinue | ForEach-Object {
        $oemPath = $_.PSPath
        if (Set-RegistryValue -Path $oemPath -Name "DisableForceFeedback" -Value 1 -Type DWord -BackupName "ctrl_ffb") { $ok++ }
        if (Set-RegistryValue -Path $oemPath -Name "EnableDefaultAutoCenter" -Value 0 -Type DWord -BackupName "ctrl_ffb_2") { $ok++ }
    }
    
    Write-Log "Controller Force Feedback: $ok settings applied" "OK"
    return @{RebootRequired=$reboot; Applied=$ok}
}

Write-Log "Safe tweaks module loaded (40 tweaks)" "DEBUG"
