using System.Management;
using System.Runtime.InteropServices;
using ZeroDelay.Models;

namespace ZeroDelay.Services;

public class WatchdogService : IDisposable
{
    private ManagementEventWatcher? _processWatcher;
    private readonly PowerShellEngine _engine;
    private readonly ProfileManager _profileManager;
    private readonly string _rootDir;
    private bool _enabled;
    
    public event Action<string>? OnGameLaunched;
    public event Action<string>? OnGameExited;
    
    [DllImport("kernel32.dll")]
    private static extern IntPtr OpenProcess(int dwDesiredAccess, bool bInheritHandle, int dwProcessId);
    
    [DllImport("kernel32.dll")]
    private static extern bool SetPriorityClass(IntPtr handle, uint dwPriorityClass);
    
    [DllImport("kernel32.dll")]
    private static extern bool SetProcessAffinityMask(IntPtr handle, IntPtr dwProcessAffinityMask);
    
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr handle);
    
    private const int PROCESS_SET_INFORMATION = 0x0200;
    private const uint HIGH_PRIORITY_CLASS = 0x00000080;
    private const uint REALTIME_PRIORITY_CLASS = 0x00000100;
    private const uint ABOVE_NORMAL_PRIORITY_CLASS = 0x00008000;
    
    public WatchdogService(PowerShellEngine engine, ProfileManager profileManager, string rootDir)
    {
        _engine = engine;
        _profileManager = profileManager;
        _rootDir = rootDir;
        _enabled = true;
    }
    
    public void Start()
    {
        if (!_enabled) return;
        
        _engine.Log("Watchdog: Starting game process monitor...", "INFO");
        
        var query = new WqlEventQuery(
            "SELECT * FROM Win32_ProcessStartTrace");
        
        _processWatcher = new ManagementEventWatcher(query);
        _processWatcher.EventArrived += OnProcessStarted;
        _processWatcher.Start();
        
        // Also monitor process exits
        var exitQuery = new WqlEventQuery(
            "SELECT * FROM Win32_ProcessStopTrace");
        var exitWatcher = new ManagementEventWatcher(exitQuery);
        exitWatcher.EventArrived += OnProcessStopped;
        exitWatcher.Start();
        
        _engine.Log("Watchdog: Active - monitoring 0 profile(s)", "INFO");
    }
    
    private void OnProcessStarted(object sender, EventArrivedEventArgs e)
    {
        try
        {
            var processName = e.NewEvent.Properties["ProcessName"]?.Value?.ToString() ?? "";
            var processId = Convert.ToInt32(e.NewEvent.Properties["ProcessID"]?.Value ?? 0);
            
            if (string.IsNullOrEmpty(processName) || processId == 0) return;
            
            // Check if this is a known game
            var profile = _profileManager.FindProfileByExe(processName);
            if (profile == null || !profile.AutoApply) return;
            
            _engine.Log($"Watchdog: Game detected: {processName} (PID: {processId})", "INFO");
            OnGameLaunched?.Invoke(processName);
            
            // Apply CPU optimizations
            System.Threading.Thread.Sleep(2000); // Wait for game to initialize
            
            ApplyProcessOptimizations(processId, profile);
            ApplyNvidiaProfile(processName, profile);
            AddDefenderExclusions(profile);
            
            _engine.Log($"Watchdog: Applied optimizations for {profile.Name}", "OK");
        }
        catch (Exception ex)
        {
            _engine.Log($"Watchdog error: {ex.Message}", "ERROR");
        }
    }
    
    private void OnProcessStopped(object sender, EventArrivedEventArgs e)
    {
        try
        {
            var processName = e.NewEvent.Properties["ProcessName"]?.Value?.ToString() ?? "";
            var profile = _profileManager.FindProfileByExe(processName);
            if (profile != null)
            {
                _engine.Log($"Watchdog: Game exited: {processName}", "INFO");
                OnGameExited?.Invoke(processName);
            }
        }
        catch { }
    }
    
    private void ApplyProcessOptimizations(int processId, GameProfile profile)
    {
        try
        {
            var handle = OpenProcess(PROCESS_SET_INFORMATION, false, processId);
            if (handle == IntPtr.Zero) return;
            
            // Priority
            uint priority = profile.CpuConfig.Priority switch
            {
                "High" => HIGH_PRIORITY_CLASS,
                "AboveNormal" => ABOVE_NORMAL_PRIORITY_CLASS,
                "Realtime" => REALTIME_PRIORITY_CLASS,
                _ => HIGH_PRIORITY_CLASS
            };
            SetPriorityClass(handle, priority);
            
            // Affinity
            if (!string.IsNullOrEmpty(profile.CpuConfig.AffinityMask))
            {
                var mask = Convert.ToInt64(profile.CpuConfig.AffinityMask, 16);
                SetProcessAffinityMask(handle, (IntPtr)mask);
            }
            
            CloseHandle(handle);
        }
        catch (Exception ex)
        {
            _engine.Log($"Process optimization failed: {ex.Message}", "ERROR");
        }
    }
    
    private void ApplyNvidiaProfile(string exeName, GameProfile profile)
    {
        var inspectorPath = Path.Combine(_rootDir, "tools", "nvidia-profile-inspector.exe");
        if (!File.Exists(inspectorPath)) return;
        
        try
        {
            var args = $"silent -assign \"{exeName}\"";
            if (profile.GpuConfig.UltraLowLatency) args += " -latency:1";
            if (profile.GpuConfig.VSyncOff) args += " -vsync:0";
            if (profile.GpuConfig.MaxPrerenderedFrames > 0) args += $" -maxprerenderedframes:{profile.GpuConfig.MaxPrerenderedFrames}";
            
            System.Diagnostics.Process.Start(inspectorPath, args);
        }
        catch { }
    }
    
    private void AddDefenderExclusions(GameProfile profile)
    {
        if (!profile.DefenderExclusion) return;
        try
        {
            var exclusions = new List<string>();
            if (!string.IsNullOrEmpty(profile.ExePath))
                exclusions.Add(Path.GetDirectoryName(profile.ExePath) ?? "");
            exclusions.AddRange(profile.AdditionalPaths);
            
            foreach (var path in exclusions)
            {
                if (Directory.Exists(path))
                {
                    System.Diagnostics.Process.Start("powershell", 
                        $"-Command Add-MpPreference -ExclusionPath '{path}'");
                }
            }
        }
        catch { }
    }
    
    public void Stop()
    {
        _processWatcher?.Stop();
        _engine.Log("Watchdog: Stopped", "INFO");
    }
    
    public void Dispose()
    {
        Stop();
        _processWatcher?.Dispose();
    }
}
