using Newtonsoft.Json;

namespace ZeroDelay.Models;

public class SystemInfo
{
    public string Os { get; set; } = "";
    public string Build { get; set; } = "";
    public string Cpu { get; set; } = "";
    public int Cores { get; set; }
    public int Threads { get; set; }
    public string Gpu { get; set; } = "";
    public double RamGb { get; set; }
    public bool IsNvidia { get; set; }
    public string? FortnitePath { get; set; }
    public bool IsAdmin { get; set; }
    public bool VbsEnabled { get; set; }
    public string? PowerPlan { get; set; }
    public double TimerMs { get; set; }
}

public class GameProfile
{
    public string Name { get; set; } = "";
    public string ExePath { get; set; } = "";
    public string ExeName { get; set; } = "";
    public string Launcher { get; set; } = ""; // Steam, Epic, BattleNet, Xbox, Custom
    public CpuConfig CpuConfig { get; set; } = new();
    public GpuConfig GpuConfig { get; set; } = new();
    public bool AutoApply { get; set; } = true;
    public bool DefenderExclusion { get; set; } = true;
    public List<string> AdditionalPaths { get; set; } = new();
}

public class CpuConfig
{
    public string Priority { get; set; } = "High"; // Idle, BelowNormal, Normal, AboveNormal, High, Realtime
    public string AffinityMask { get; set; } = ""; // hex mask, empty = auto
    public bool CoreParkingOff { get; set; } = true;
}

public class GpuConfig
{
    public bool UltraLowLatency { get; set; } = true;
    public bool VSyncOff { get; set; } = true;
    public int MaxPrerenderedFrames { get; set; } = 1;
    public string PowerManagement { get; set; } = "MaximumPerformance";
    public int FrameRateCap { get; set; } = 0; // 0 = no cap
}

public class BenchmarkResult
{
    public DateTime Timestamp { get; set; } = DateTime.Now;
    public double TimerMs { get; set; }
    public double AvgJitterMs { get; set; }
    public double MaxJitterMs { get; set; }
    public double? DpcUs { get; set; }
    public double? IsrPercent { get; set; }
    public string PowerPlan { get; set; } = "";
    public int Samples { get; set; }
    public string Mode { get; set; } = ""; // "pre" or "post"
}

public class TweakProgress
{
    public int Percent { get; set; }
    public string Status { get; set; } = "";
}

public class AppConfig
{
    public bool StartMinimized { get; set; } = true;
    public bool WatchdogEnabled { get; set; } = true;
    public bool AutoOptimizeOnBoot { get; set; } = false;
    public string LastMode { get; set; } = "Safe"; // Safe, Aggressive
    public List<string> ExcludedGames { get; set; } = new();
    public bool TimerServiceEnabled { get; set; } = true;
    public bool MemoryCleanerEnabled { get; set; } = true;
    public int MemoryCleanIntervalMin { get; set; } = 5;
}

public class LogEntry
{
    public DateTime Timestamp { get; set; } = DateTime.Now;
    public string Message { get; set; } = "";
    public string Level { get; set; } = "INFO"; // DEBUG, INFO, OK, WARN, ERROR, SECTION
}
