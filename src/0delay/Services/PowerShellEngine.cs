using System.Collections.ObjectModel;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using Microsoft.PowerShell;
using ZeroDelay.Models;

namespace ZeroDelay.Services;

public class PowerShellEngine : IDisposable
{
    private RunspacePool? _pool;
    private readonly string _rootDir;
    private readonly string _tweaksDir;
    private readonly string _backupDir;
    private readonly string _logFile;
    
    public ObservableCollection<LogEntry> Logs { get; } = new();
    public event Action<LogEntry>? OnLog;
    public event Action<TweakProgress>? OnProgress;
    
    public PowerShellEngine(string rootDir)
    {
        _rootDir = rootDir;
        _tweaksDir = Path.Combine(rootDir, "engine");
        _backupDir = Path.Combine(rootDir, "backup");
        _logFile = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Desktop), "0delay_log.txt");
        File.WriteAllText(_logFile, $"=== 0DELAY v2 Log - {DateTime.Now:yyyy-MM-dd HH:mm:ss} ==={Environment.NewLine}");
    }
    
    public void Initialize()
    {
        Log($"RootDir: {_rootDir}", "DEBUG");
        Log($"EngineDir: {_tweaksDir}", "DEBUG");
        
        try
        {
            var commonPath = Path.Combine(_tweaksDir, "common.psm1");
            var safePath = Path.Combine(_tweaksDir, "safe.psm1");
            var condPath = Path.Combine(_tweaksDir, "conditional.psm1");
            
            if (!File.Exists(commonPath))
            {
                Log($"ERROR: common.psm1 not found at {commonPath}", "ERROR");
                return;
            }
            
            var iss = InitialSessionState.CreateDefault();
            iss.ExecutionPolicy = ExecutionPolicy.Bypass;
            iss.ImportPSModule(new[] { commonPath, safePath, condPath });
            
            _pool = RunspaceFactory.CreateRunspacePool(iss);
            _pool.SetMaxRunspaces(8);
            _pool.Open();
            
            using var ps = PowerShell.Create();
            ps.RunspacePool = _pool;
            ps.AddScript($"Initialize-Common -BackupDirectory '{_backupDir}';");
            ps.Invoke();
            
            var errs = ps.Streams.Error.Select(e => e.ToString()).ToList();
            if (errs.Count > 0)
                foreach (var e in errs) Log($"PS Init Error: {e}", "ERROR");
            else
                Log("PowerShell engine initialized (pool)", "OK");
        }
        catch (Exception ex)
        {
            Log($"Engine init failed: {ex.Message}", "ERROR");
        }
    }
    
    public void Log(string message, string level = "INFO")
    {
        var entry = new LogEntry { Message = message, Level = level };
        System.Windows.Application.Current?.Dispatcher.Invoke(() => Logs.Add(entry));
        OnLog?.Invoke(entry);
        try { File.AppendAllText(_logFile, $"[{entry.Timestamp:HH:mm:ss}] [{level}] {message}{Environment.NewLine}"); }
        catch { }
    }
    
    public void ReportProgress(int percent, string status)
    {
        var prog = new TweakProgress { Percent = percent, Status = status };
        System.Windows.Application.Current?.Dispatcher.Invoke(() => OnProgress?.Invoke(prog));
    }
    
    public SystemInfo? GetSystemInfo()
    {
        try
        {
            var result = RunScript(@"
                $info = Get-SystemInfo;
                $timer = Get-CurrentTimerResolution;
                $info['TimerMs'] = $timer.Current;
                ConvertTo-Json $info -Compress;
            ");
            if (result?.Count > 0)
            {
                var json = result[0]?.ToString() ?? "";
                if (!string.IsNullOrEmpty(json) && json != "null")
                    return Newtonsoft.Json.JsonConvert.DeserializeObject<SystemInfo>(json);
            }
            Log($"GetSystemInfo failed: result count={result?.Count ?? 0}", "WARN");
        }
        catch (Exception ex)
        {
            Log($"GetSystemInfo failed: {ex.Message}", "ERROR");
        }
        return null;
    }
    
    public Task<int> RunOptimizationAsync(bool aggressiveMode, IProgress<(int, string)>? progress = null)
    {
        var applied = 0;
        var rebootRequired = false;
        
        var tweaks = new List<(string Fn, string Name, int Weight)>
        {
            ("Invoke-MouseAccelerationDisable", "Mouse Acceleration OFF", 2),
            ("Invoke-TimerResolution", "Timer Resolution 0.5ms", 2),
            ("Invoke-GameBarDisable", "Game Bar/DVR Disabled", 2),
            ("Invoke-FullscreenOptimizationsOff", "Fullscreen Optimizations OFF", 2),
            ("Invoke-KeyboardOptimize", "Keyboard Response Max", 2),
            ("Invoke-NVIDIAPowerMaxPerf", "NVIDIA: Max Performance", 2),
            ("Invoke-NVIDIAUltraLowLatency", "NVIDIA: Ultra Low Latency", 2),
            ("Invoke-NVIDIAMaxPrerenderedFrames", "NVIDIA: Pre-Rendered Frames=1", 2),
            ("Invoke-NVIDIAVSyncOff", "NVIDIA: V-Sync OFF", 2),
            ("Invoke-NVIDIAShaderCacheBoost", "NVIDIA: Shader Cache 100GB", 2),
            ("Invoke-UltimatePowerPlan", "Ultimate Performance Power Plan", 4),
            ("Invoke-CoreParkingOff", "Core Parking OFF", 4),
            ("Invoke-CStatesOff", "C-States Disabled", 4),
            ("Invoke-Win32PrioritySeparation", "Foreground Priority Boost", 2),
            ("Invoke-PowerThrottlingOff", "Power Throttling OFF", 2),
            ("Invoke-NagleDisable", "Nagle Algorithm OFF", 2),
            ("Invoke-NetworkThrottling", "Network Throttling OFF", 2),
            ("Invoke-TCPOptimizations", "TCP Optimizations", 2),
            ("Invoke-DNSSetCloudflare", "DNS: 1.1.1.1", 2),
            ("Invoke-RSSOptimize", "RSS Optimized", 2),
            ("Invoke-NICAdvancedSettings", "NIC Advanced Settings", 2),
            ("Invoke-VisualEffectsOff", "Visual Effects OFF", 2),
            ("Invoke-TransparencyOff", "Transparency OFF", 2),
            ("Invoke-MSIModeGPU", "MSI Mode: GPU", 2),
            ("Invoke-MSIModeUSB", "MSI Mode: USB", 2),
            ("Invoke-MSIModeNIC", "MSI Mode: NIC", 2),
            ("Invoke-USBSelectiveSuspendOff", "USB Selective Suspend OFF", 2),
            ("Invoke-HAGSOn", "HAGS ON", 2),
            ("Invoke-MPODisable", "MPO Disabled", 2),
            ("Invoke-DefenderExclusions", "Defender Exclusions", 2),
            ("Invoke-SysMainDisable", "SysMain Disabled", 2),
            ("Invoke-SearchIndexingDisable", "Search Indexing Stopped", 2),
            ("Invoke-TelemetryDisable", "Telemetry Disabled", 2),
            ("Invoke-BackgroundAppsDisable", "Background Apps OFF", 2),
            ("Invoke-MSIModeNVMe", "MSI Mode: NVMe", 2),
            ("Invoke-DisableDWMAnimations", "DWM Animations OFF", 2),
            ("Invoke-ControllerForceFeedbackOff", "Controller Feedback OFF", 2),
        };
        
        if (aggressiveMode)
        {
            tweaks.AddRange(new[]
            {
                ("Invoke-HPETOff", "HPET OFF", 2),
                ("Invoke-SpectreMeltdownOff", "Spectre/Meltdown OFF", 3),
                ("Invoke-VBSMemoryIntegrityOff", "VBS/Memory Integrity OFF", 3),
                ("Invoke-InterruptAffinityOptimize", "Interrupt Affinity", 2),
                ("Invoke-ProcessPriorityBoost", "Process Priority Boost", 2),
                ("Invoke-CPUAffinityReserve", "CPU Affinity Reserved", 2),
                ("Invoke-WriteCacheBufferFlushingOff", "Write Cache Flushing OFF", 2),
                ("Invoke-LargeSystemCache", "Large System Cache", 2),
                ("Invoke-TimerResolutionPersistent", "Persistent Timer Resolution", 3),
            });
        }
        
        var totalWeight = tweaks.Sum(t => t.Weight);
        var currentWeight = 0;
        
        Log("========================================", "SECTION");
        Log($"0DELAY OPTIMIZATION - {(aggressiveMode ? "AGGRESSIVE" : "SAFE")} MODE", "SECTION");
        Log("========================================", "SECTION");
        
        foreach (var (fn, name, weight) in tweaks)
        {
            currentWeight += weight;
            var percent = (int)Math.Round((double)currentWeight / totalWeight * 100);
            ReportProgress(percent, name);
            Log($"Applying: {name}", "INFO");
            
            try
            {
                var result = RunScript($"$result = {fn}; ConvertTo-Json $result -Compress");
                if (result?.Count > 0)
                {
                    var json = result[0]?.ToString() ?? "";
                    if (!string.IsNullOrEmpty(json) && json != "null")
                    {
                        var obj = Newtonsoft.Json.JsonConvert.DeserializeObject<dynamic>(json);
                        if (obj != null)
                        {
                            int a = (int?)obj["Applied"] ?? 0;
                            bool r = (bool?)obj["RebootRequired"] ?? false;
                            applied += a;
                            if (r) rebootRequired = true;
                            Log($"  Applied: {a} changes", "OK");
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                Log($"  ERROR: {ex.Message}", "ERROR");
            }
        }
        
        ReportProgress(100, "Complete");
        Log("========================================", "SECTION");
        Log($"OPTIMIZATION COMPLETE - Changes: {applied}", "SECTION");
        Log("========================================", "SECTION");
        if (rebootRequired) Log("REBOOT REQUIRED for changes to take effect!", "WARN");
        
        return Task.FromResult(applied);
    }
    
    public string? RunBenchmark(int durationSec = 10)
    {
        try
        {
            var benchmarkScript = Path.Combine(_rootDir, "benchmark.ps1");
            if (!File.Exists(benchmarkScript)) return null;
            using var ps = PowerShell.Create();
            ps.RunspacePool = _pool;
            ps.AddScript($"& '{benchmarkScript}' -DurationSec {durationSec}");
            var results = ps.Invoke();
            return string.Join("\n", results.Select(r => r.ToString()));
        }
        catch (Exception ex) { return $"Benchmark failed: {ex.Message}"; }
    }
    
    public bool RunRestore()
    {
        try
        {
            var restoreScript = Path.Combine(_rootDir, "restore.ps1");
            if (!File.Exists(restoreScript)) return false;
            using var ps = PowerShell.Create();
            ps.RunspacePool = _pool;
            ps.AddScript($"& '{restoreScript}'");
            ps.Invoke();
            return true;
        }
        catch { return false; }
    }
    
    private Collection<PSObject>? RunScript(string script)
    {
        try
        {
            using var ps = PowerShell.Create();
            ps.RunspacePool = _pool;
            ps.AddScript(script);
            return ps.Invoke();
        }
        catch (Exception ex)
        {
            Log($"PowerShell error: {ex.Message}", "ERROR");
            return null;
        }
    }
    
    public void Dispose()
    {
        _pool?.Dispose();
    }
}
