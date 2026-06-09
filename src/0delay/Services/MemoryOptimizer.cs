using System.Runtime.InteropServices;

namespace ZeroDelay.Services;

public class MemoryOptimizer : IDisposable
{
    private readonly PowerShellEngine _engine;
    private CancellationTokenSource? _cts;
    private bool _enabled;
    private int _intervalMin;
    
    [DllImport("kernel32.dll")]
    private static extern bool SetProcessWorkingSetSize(IntPtr process, int minSize, int maxSize);
    
    [DllImport("psapi.dll")]
    private static extern int EmptyWorkingSet(IntPtr process);
    
    public MemoryOptimizer(PowerShellEngine engine, int intervalMin = 5)
    {
        _engine = engine;
        _intervalMin = intervalMin;
        _enabled = true;
    }
    
    public void Start()
    {
        if (!_enabled) return;
        _cts = new CancellationTokenSource();
        
        _ = Task.Run(async () =>
        {
            _engine.Log("Memory Optimizer: Active (standby list cleaner)", "INFO");
            
            while (!_cts.Token.IsCancellationRequested)
            {
                try
                {
                    await Task.Delay(TimeSpan.FromMinutes(_intervalMin), _cts.Token);
                    CleanStandbyList();
                    TrimProcessWorkingSets();
                }
                catch (OperationCanceledException) { break; }
                catch { }
            }
        }, _cts.Token);
    }
    
    private void CleanStandbyList()
    {
        try
        {
            // Trim working set of current process
            using var currentProcess = System.Diagnostics.Process.GetCurrentProcess();
            EmptyWorkingSet(currentProcess.Handle);
        }
        catch (Exception ex)
        {
            _engine.Log($"Memory cleanup: {ex.Message}", "DEBUG");
        }
    }
    
    private void TrimProcessWorkingSets()
    {
        try
        {
            foreach (var proc in System.Diagnostics.Process.GetProcesses())
            {
                try
                {
                    if (proc.WorkingSet64 > 200 * 1024 * 1024 && // > 200MB
                        proc.ProcessName != "0delay" &&
                        proc.ProcessName != "explorer" &&
                        proc.ProcessName != "dwm")
                    {
                        EmptyWorkingSet(proc.Handle);
                    }
                }
                catch { }
            }
        }
        catch { }
    }
    
    public void Stop()
    {
        _cts?.Cancel();
        _engine.Log("Memory Optimizer: Stopped", "INFO");
    }
    
    public void Dispose()
    {
        Stop();
        _cts?.Dispose();
    }
}
