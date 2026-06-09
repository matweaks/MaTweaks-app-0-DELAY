using Newtonsoft.Json;
using ZeroDelay.Models;

namespace ZeroDelay.Services;

public class BenchmarkHistory
{
    private readonly string _historyDir;
    private readonly List<BenchmarkResult> _history = new();
    
    public IReadOnlyList<BenchmarkResult> Results => _history.AsReadOnly();
    public BenchmarkResult? LastResult => _history.LastOrDefault();
    
    public BenchmarkHistory(string rootDir)
    {
        _historyDir = Path.Combine(rootDir, "history");
        Directory.CreateDirectory(_historyDir);
        LoadHistory();
    }
    
    private void LoadHistory()
    {
        try
        {
            _history.Clear();
            if (!Directory.Exists(_historyDir)) return;
            
            foreach (var file in Directory.GetFiles(_historyDir, "*.json").OrderBy(f => f))
            {
                var json = File.ReadAllText(file);
                var result = JsonConvert.DeserializeObject<BenchmarkResult>(json);
                if (result != null) _history.Add(result);
            }
        }
        catch { }
    }
    
    public void SaveResult(BenchmarkResult result)
    {
        var file = Path.Combine(_historyDir, $"bench_{result.Timestamp:yyyyMMdd_HHmmss}.json");
        var json = JsonConvert.SerializeObject(result, Formatting.Indented);
        File.WriteAllText(file, json);
        _history.Add(result);
    }
    
    public string GetComparisonDelta()
    {
        if (_history.Count < 2) return "Need 2+ benchmarks for comparison";
        
        var pre = _history[^2];
        var post = _history[^1];
        
        return $@"
Pre  -> Timer: {pre.TimerMs:F3}ms | Jitter avg: {pre.AvgJitterMs:F3}ms | Jitter max: {pre.MaxJitterMs:F3}ms
Post -> Timer: {post.TimerMs:F3}ms | Jitter avg: {post.AvgJitterMs:F3}ms | Jitter max: {post.MaxJitterMs:F3}ms
Delta: Timer {(post.TimerMs - pre.TimerMs):F3}ms | Jitter avg {(post.AvgJitterMs - pre.AvgJitterMs):F3}ms";
    }
}
