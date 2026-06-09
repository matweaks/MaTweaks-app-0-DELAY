using System.IO;
using System.Threading;
using System.Windows;
using ZeroDelay.Services;
using ZeroDelay.ViewModels;

namespace ZeroDelay;

public partial class App : Application
{
    private static readonly Mutex _mutex = new(true, "0DELAY_SingleInstance");
    private PowerShellEngine? _engine;
    private MainViewModel? _viewModel;
    private ProfileManager? _profileManager;
    private WatchdogService? _watchdog;
    private MemoryOptimizer? _memoryOptimizer;
    private RollbackManager? _rollbackManager;
    private NetworkOptimizer? _networkOptimizer;
    private BenchmarkHistory? _benchmarkHistory;
    
    private static string FindRootDir()
    {
        var exeDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
        var logFile = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Desktop), "0delay_log.txt");
        File.AppendAllText(logFile, $"[FINDROOT] exeDir: {exeDir}\n");

        var dir = exeDir;
        for (int i = 0; i < 10; i++)
        {
            var enginePath = Path.Combine(dir, "engine");
            var exists = Directory.Exists(enginePath);
            File.AppendAllText(logFile, $"[FINDROOT] i={i} check: {enginePath} -> {exists}\n");
            if (exists)
            {
                File.AppendAllText(logFile, $"[FINDROOT] FOUND at: {dir}\n");
                return dir;
            }
            var parent = Directory.GetParent(dir);
            if (parent == null) break;
            dir = parent.FullName;
        }
        File.AppendAllText(logFile, $"[FINDROOT] NOT FOUND, using exeDir\n");
        return exeDir;
    }
    
    protected override void OnStartup(StartupEventArgs e)
    {
        // Single instance check
        if (!_mutex.WaitOne(TimeSpan.Zero, true))
        {
            MessageBox.Show("0DELAY is already running.\nCheck the system tray.", "0DELAY", MessageBoxButton.OK, MessageBoxImage.Information);
            Application.Current.Shutdown();
            return;
        }
        
        base.OnStartup(e);
        var rootDir = FindRootDir();

        _engine = new PowerShellEngine(rootDir);
        _engine.Initialize();
        
        _profileManager = new ProfileManager(rootDir);
        _rollbackManager = new RollbackManager(Path.Combine(rootDir, "backup"), _engine);
        _networkOptimizer = new NetworkOptimizer(_engine);
        _benchmarkHistory = new BenchmarkHistory(rootDir);
        _watchdog = new WatchdogService(_engine, _profileManager, rootDir);
        _memoryOptimizer = new MemoryOptimizer(_engine, intervalMin: 5);
        
        _viewModel = new MainViewModel(
            _engine, _profileManager, _watchdog, _memoryOptimizer,
            _rollbackManager, _networkOptimizer, _benchmarkHistory);
        
        var window = new MainWindow
        {
            DataContext = _viewModel
        };
        
        _ = _viewModel.LoadSystemInfo();
        window.Show();
    }
    
    protected override void OnExit(ExitEventArgs e)
    {
        _watchdog?.Dispose();
        _memoryOptimizer?.Dispose();
        _engine?.Dispose();
        _mutex.ReleaseMutex();
        _mutex.Dispose();
        base.OnExit(e);
    }
}
