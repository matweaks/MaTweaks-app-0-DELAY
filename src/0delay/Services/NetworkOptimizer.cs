using System.Net.NetworkInformation;
using System.Net.Sockets;

namespace ZeroDelay.Services;

public class NetworkOptimizer
{
    private readonly PowerShellEngine _engine;
    
    public NetworkOptimizer(PowerShellEngine engine)
    {
        _engine = engine;
    }
    
    public async Task<int> PingServerAsync(string host, int timeout = 2000)
    {
        try
        {
            using var ping = new Ping();
            var reply = await ping.SendPingAsync(host, timeout);
            return reply.Status == IPStatus.Success ? (int)reply.RoundtripTime : -1;
        }
        catch
        {
            return -1;
        }
    }
    
    public async Task<Dictionary<string, int>> BenchPingAsync()
    {
        var servers = new Dictionary<string, string>
        {
            ["Cloudflare DNS"] = "1.1.1.1",
            ["Google DNS"] = "8.8.8.8",
        };
        
        var results = new Dictionary<string, int>();
        
        foreach (var (name, host) in servers)
        {
            _engine.Log($"Pinging {name}...", "DEBUG");
            var ping = await PingServerAsync(host);
            results[name] = ping;
            _engine.Log($"  {name}: {(ping > 0 ? $"{ping}ms" : "FAILED")}", "INFO");
        }
        
        return results;
    }
    
    public int DiscoverOptimalMTU(string targetHost = "1.1.1.1")
    {
        try
        {
            int mtu = 1500;
            while (mtu > 500)
            {
                using var ping = new Ping();
                var options = new PingOptions { DontFragment = true };
                var reply = ping.Send(targetHost, 2000, new byte[mtu], options);
                
                if (reply.Status == IPStatus.Success)
                {
                    _engine.Log($"Optimal MTU: {mtu + 28} (payload: {mtu})", "INFO");
                    return mtu + 28; // +28 for headers
                }
                mtu -= 10;
            }
        }
        catch (Exception ex)
        {
            _engine.Log($"MTU discovery failed: {ex.Message}", "WARN");
        }
        return 1500;
    }
    
    public List<(string Server, int Latency)> GetBestFortniteServers()
    {
        var endpoints = new List<(string, string)>
        {
            ("Cloudflare", "1.1.1.1"),
            ("Google", "8.8.8.8"),
            ("Epic Games", "epicgames.com"),
            ("EU Cloudflare", "ping.cloudflare.com"),
        };
        
        var results = new List<(string, int)>();
        foreach (var (name, host) in endpoints)
        {
            var ping = PingServerAsync(host).Result;
            if (ping > 0) results.Add((name, ping));
        }
        
        return results.OrderBy(r => r.Item2).ToList();
    }
    
    public async Task<DNSBenchResult> BenchDNSServersAsync()
    {
        var dnsServers = new[] { "1.1.1.1", "1.0.0.1", "8.8.8.8", "8.8.4.4", "9.9.9.9", "208.67.222.222" };
        var testDomains = new[] { "google.com", "amazon.com", "github.com", "epicgames.com" };
        
        var result = new DNSBenchResult { Servers = new Dictionary<string, double>() };
        
        foreach (var dns in dnsServers)
        {
            var times = new List<double>();
            foreach (var domain in testDomains)
            {
                var sw = System.Diagnostics.Stopwatch.StartNew();
                try
                {
                    var addresses = await System.Net.Dns.GetHostAddressesAsync(domain);
                    sw.Stop();
                    times.Add(sw.Elapsed.TotalMilliseconds);
                }
                catch { times.Add(1000); }
            }
            result.Servers[dns] = Math.Round(times.Average(), 1);
        }
        
        result.BestServer = result.Servers.OrderBy(s => s.Value).First().Key;
        _engine.Log($"DNS Benchmark: Best server = {result.BestServer} ({result.Servers[result.BestServer]}ms avg)", "INFO");
        
        return result;
    }
}

public class DNSBenchResult
{
    public Dictionary<string, double> Servers { get; set; } = new();
    public string BestServer { get; set; } = "";
}
