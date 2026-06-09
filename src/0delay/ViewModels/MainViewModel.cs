using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Runtime.CompilerServices;
using System.Windows.Input;
using ZeroDelay.Models;
using ZeroDelay.Services;

namespace ZeroDelay.ViewModels;

public class MainViewModel : INotifyPropertyChanged
{
    private readonly PowerShellEngine _engine;
    private readonly ProfileManager _profileManager;
    private readonly WatchdogService _watchdog;
    private readonly MemoryOptimizer _memoryOptimizer;
    private readonly RollbackManager _rollbackManager;
    private readonly NetworkOptimizer _networkOptimizer;
    private readonly BenchmarkHistory _benchmarkHistory;
    
    public ObservableCollection<LogEntry> Logs => _engine.Logs;
    
    private string _statusText = "Ready";
    public string StatusText { get => _statusText; set { _statusText = value; OnPropertyChanged(); } }
    
    private string _statusColor = "#FF00D68F";
    public string StatusColor { get => _statusColor; set { _statusColor = value; OnPropertyChanged(); } }
    
    private bool _isOptimizing;
    public bool IsOptimizing { get => _isOptimizing; set { _isOptimizing = value; OnPropertyChanged(); } }
    
    private bool _aggressiveMode;
    public bool AggressiveMode { get => _aggressiveMode; set { _aggressiveMode = value; OnPropertyChanged(); } }
    
    private int _progressPercent;
    public int ProgressPercent { get => _progressPercent; set { _progressPercent = value; OnPropertyChanged(); } }
    
    private string _currentTweak = "";
    public string CurrentTweak { get => _currentTweak; set { _currentTweak = value; OnPropertyChanged(); } }
    
    private bool _progressVisible;
    public bool ProgressVisible { get => _progressVisible; set { _progressVisible = value; OnPropertyChanged(); } }
    
    private string _gpuLabel = "Detecting...";
    public string GpuLabel { get => _gpuLabel; set { _gpuLabel = value; OnPropertyChanged(); } }
    
    private string _fortniteLabel = "Detecting...";
    public string FortniteLabel { get => _fortniteLabel; set { _fortniteLabel = value; OnPropertyChanged(); } }
    
    private string _timerLabel = "? ms";
    public string TimerLabel { get => _timerLabel; set { _timerLabel = value; OnPropertyChanged(); } }
    
    private string _dashboardCpu = "?%";
    public string DashboardCpu { get => _dashboardCpu; set { _dashboardCpu = value; OnPropertyChanged(); } }
    
    private string _dashboardRam = "? GB";
    public string DashboardRam { get => _dashboardRam; set { _dashboardRam = value; OnPropertyChanged(); } }
    
    private bool _watchdogActive;
    public bool WatchdogActive { get => _watchdogActive; set { _watchdogActive = value; OnPropertyChanged(); } }
    
    private bool _memoryCleanerActive;
    public bool MemoryCleanerActive { get => _memoryCleanerActive; set { _memoryCleanerActive = value; OnPropertyChanged(); } }
    
    private string _networkStatus = "?";
    public string NetworkStatus { get => _networkStatus; set { _networkStatus = value; OnPropertyChanged(); } }
    
    private string _benchmarkDelta = "";
    public string BenchmarkDelta { get => _benchmarkDelta; set { _benchmarkDelta = value; OnPropertyChanged(); } }
    
    public ObservableCollection<GameProfile> Profiles { get; } = new();
    public ObservableCollection<BenchmarkResult> BenchmarkHistoryCollection { get; } = new();
    
    public ICommand OptimizeCommand { get; }
    public ICommand RestoreCommand { get; }
    public ICommand BenchmarkCommand { get; }
    public ICommand ToggleWatchdogCommand { get; }
    public ICommand ToggleMemoryCleanerCommand { get; }
    public ICommand RunHealthCheckCommand { get; }
    public ICommand RunPingBenchCommand { get; }
    public ICommand ScanGamesCommand { get; }
    
    public MainViewModel(
        PowerShellEngine engine,
        ProfileManager profileManager,
        WatchdogService watchdog,
        MemoryOptimizer memoryOptimizer,
        RollbackManager rollbackManager,
        NetworkOptimizer networkOptimizer,
        BenchmarkHistory benchmarkHistory)
    {
        _engine = engine;
        _profileManager = profileManager;
        _watchdog = watchdog;
        _memoryOptimizer = memoryOptimizer;
        _rollbackManager = rollbackManager;
        _networkOptimizer = networkOptimizer;
        _benchmarkHistory = benchmarkHistory;
        
        _engine.OnLog += (log) =>
        {
            System.Windows.Application.Current?.Dispatcher.Invoke(() =>
            {
                if (log.Level == "ERROR") StatusText = "Error";
                else if (log.Level == "WARN") StatusText = "Warning";
            });
        };
        
        _engine.OnProgress += (prog) =>
        {
            System.Windows.Application.Current?.Dispatcher.Invoke(() =>
            {
                ProgressPercent = prog.Percent;
                CurrentTweak = prog.Status;
                ProgressVisible = prog.Percent < 100;
            });
        };
        
        _watchdog.OnGameLaunched += (game) => StatusText = $"Game: {game}";
        _watchdog.OnGameExited += (_) => StatusText = "Ready";
        
        OptimizeCommand = new RelayCommand(async _ => await OptimizeAsync(), _ => !IsOptimizing);
        RestoreCommand = new RelayCommand(_ => Restore(), _ => !IsOptimizing);
        BenchmarkCommand = new RelayCommand(async _ => await BenchmarkAsync(), _ => !IsOptimizing);
        ToggleWatchdogCommand = new RelayCommand(_ => ToggleWatchdog());
        ToggleMemoryCleanerCommand = new RelayCommand(_ => ToggleMemoryCleaner());
        RunHealthCheckCommand = new RelayCommand(_ => RunHealthCheck());
        RunPingBenchCommand = new RelayCommand(async _ => await RunPingBenchAsync());
        ScanGamesCommand = new RelayCommand(_ => ScanGames());
    }
    
    public async Task LoadSystemInfo()
    {
        await Task.Run(() =>
        {
            var info = _engine.GetSystemInfo();
            if (info != null)
            {
                System.Windows.Application.Current?.Dispatcher.Invoke(() =>
                {
                    GpuLabel = info.IsNvidia ? "NVIDIA RTX" : info.Gpu;
                    FortniteLabel = info.FortnitePath != null ? "DETECTED" : "NOT FOUND";
                    TimerLabel = info.TimerMs < 0.6 ? $"{info.TimerMs:F3} ms" :
                                 info.TimerMs < 1.1 ? $"{info.TimerMs:F3} ms" :
                                 $"{info.TimerMs:F3} ms";
                });
            }
            else
            {
                _engine.Log("GetSystemInfo returned null", "ERROR");
            }
        });
        
        // Auto-ping servers
        _ = Task.Run(async () =>
        {
            await Task.Delay(3000);
            var results = await _networkOptimizer.BenchPingAsync();
            var best = results.Where(r => r.Value > 0).OrderBy(r => r.Value).FirstOrDefault();
            System.Windows.Application.Current?.Dispatcher.Invoke(() =>
            {
                NetworkStatus = string.IsNullOrEmpty(best.Key) ? "No servers" :
                    $"{best.Key.Split('(')[0].Trim()}: {best.Value}ms";
            });
        });
        
        _watchdog.Start();
        WatchdogActive = true;
        _memoryOptimizer.Start();
        MemoryCleanerActive = true;
        
        // Dashboard updates
        _ = Task.Run(async () =>
        {
            while (true)
            {
                await Task.Delay(2000);
                try { UpdateDashboard(); } catch { }
            }
        });
    }
    
    private void UpdateDashboard()
    {
        try
        {
            using var cpuCounter = new System.Diagnostics.PerformanceCounter("Processor", "% Processor Time", "_Total");
            cpuCounter.NextValue();
            System.Threading.Thread.Sleep(100);
            var cpu = cpuCounter.NextValue();
            
            System.Windows.Application.Current?.Dispatcher.Invoke(() =>
            {
                DashboardCpu = $"{cpu:F0}%";
            });
        }
        catch { }
    }
    
    private async Task OptimizeAsync()
    {
        IsOptimizing = true;
        ProgressVisible = true;
        ProgressPercent = 0;
        StatusText = "Optimizing...";
        StatusColor = "#FFFFA500";
        
        // Create restore point (Phase 3)
        _rollbackManager.CreateSystemRestorePoint();
        
        await Task.Run(() => _engine.RunOptimizationAsync(AggressiveMode));
        
        StatusText = "Optimized";
        StatusColor = "#FF00D68F";
        IsOptimizing = false;
        ProgressVisible = false;
        
        await LoadSystemInfo();
    }
    
    private void Restore()
    {
        _engine.Log("Rolling back...", "WARN");
        _rollbackManager.RestoreAllBackups();
        _engine.Log("Restore complete. Reboot recommended.", "WARN");
        StatusText = "Restored";
        StatusColor = "#FFFFA500";
    }
    
    private async Task BenchmarkAsync()
    {
        StatusText = "Benchmarking...";
        StatusColor = "#FFFFA500";
        
        var result = new BenchmarkResult
        {
            Mode = AggressiveMode ? "aggressive" : "safe",
            Timestamp = DateTime.Now,
            Samples = 1000
        };
        
        await Task.Run(() =>
        {
            var info = _engine.GetSystemInfo();
            if (info != null)
            {
                result.TimerMs = info.TimerMs;
                result.PowerPlan = info.PowerPlan ?? "?";
            }
            
            // Run jitter test
            var jitterSamples = new List<double>();
            var sw = System.Diagnostics.Stopwatch.StartNew();
            for (int i = 0; i < 500; i++)
            {
                sw.Restart();
                System.Threading.Thread.Sleep(1);
                sw.Stop();
                jitterSamples.Add(sw.Elapsed.TotalMilliseconds - 1.0);
            }
            result.AvgJitterMs = Math.Round(jitterSamples.Average(), 3);
            result.MaxJitterMs = Math.Round(jitterSamples.Max(), 3);
        });
        
        _benchmarkHistory.SaveResult(result);
        
        BenchmarkDelta = _benchmarkHistory.GetComparisonDelta();
        
        System.Windows.Application.Current?.Dispatcher.Invoke(() =>
        {
            BenchmarkHistoryCollection.Clear();
            foreach (var r in _benchmarkHistory.Results.TakeLast(20))
                BenchmarkHistoryCollection.Add(r);
        });
        
        _engine.Log($"Benchmark: Timer={result.TimerMs:F3}ms Jitter={result.AvgJitterMs:F3}ms Max={result.MaxJitterMs:F3}ms", "OK");
        StatusText = "Benchmark Done";
        StatusColor = "#FF00D68F";
    }
    
    private void ToggleWatchdog()
    {
        if (WatchdogActive) { _watchdog.Stop(); WatchdogActive = false; }
        else { _watchdog.Start(); WatchdogActive = true; }
    }
    
    private void ToggleMemoryCleaner()
    {
        if (MemoryCleanerActive) { _memoryOptimizer.Stop(); MemoryCleanerActive = false; }
        else { _memoryOptimizer.Start(); MemoryCleanerActive = true; }
    }
    
    private void RunHealthCheck()
    {
        _engine.Log("Running Health Check...", "INFO");
        _rollbackManager.RunHealthCheck();
    }
    
    private async Task RunPingBenchAsync()
    {
        StatusText = "Pinging servers...";
        var results = await _networkOptimizer.BenchPingAsync();
        var best = results.Where(r => r.Value > 0).OrderBy(r => r.Value).FirstOrDefault();
        NetworkStatus = string.IsNullOrEmpty(best.Key) ? "N/A" : 
            $"Best: {best.Key} ({best.Value}ms)";
        StatusText = "Ping Done";
    }
    
    private void ScanGames()
    {
        _engine.Log("Scanning for installed games...", "INFO");
        var games = _profileManager.DetectInstalledGames();
        
        System.Windows.Application.Current?.Dispatcher.Invoke(() =>
        {
            Profiles.Clear();
            foreach (var game in games) Profiles.Add(game);
        });
        
        _engine.Log($"Found {games.Count} games", "OK");
    }
    
    public event PropertyChangedEventHandler? PropertyChanged;
    protected void OnPropertyChanged([CallerMemberName] string? name = null)
        => PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(name));
}
