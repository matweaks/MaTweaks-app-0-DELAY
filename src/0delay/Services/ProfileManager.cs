using Newtonsoft.Json;
using ZeroDelay.Models;

namespace ZeroDelay.Services;

public class ProfileManager
{
    private readonly string _profilesDir;
    private readonly List<GameProfile> _profiles = new();
    
    public IReadOnlyList<GameProfile> Profiles => _profiles.AsReadOnly();
    
    public ProfileManager(string rootDir)
    {
        _profilesDir = Path.Combine(rootDir, "profiles");
        Directory.CreateDirectory(_profilesDir);
        LoadProfiles();
    }
    
    private void LoadProfiles()
    {
        try
        {
            _profiles.Clear();
            if (!Directory.Exists(_profilesDir)) return;
            
            foreach (var file in Directory.GetFiles(_profilesDir, "*.json"))
            {
                var json = File.ReadAllText(file);
                var profile = JsonConvert.DeserializeObject<GameProfile>(json);
                if (profile != null) _profiles.Add(profile);
            }
        }
        catch { }
    }
    
    public GameProfile? FindProfileByExe(string exeName)
    {
        return _profiles.FirstOrDefault(p => 
            p.ExeName.Equals(exeName, StringComparison.OrdinalIgnoreCase));
    }
    
    public void SaveProfile(GameProfile profile)
    {
        var file = Path.Combine(_profilesDir, $"{SanitizeFileName(profile.Name)}.json");
        var json = JsonConvert.SerializeObject(profile, Formatting.Indented);
        File.WriteAllText(file, json);
        LoadProfiles();
    }
    
    public void DeleteProfile(string name)
    {
        var file = Path.Combine(_profilesDir, $"{SanitizeFileName(name)}.json");
        if (File.Exists(file)) File.Delete(file);
        LoadProfiles();
    }
    
    public List<GameProfile> DetectInstalledGames()
    {
        var detected = new List<GameProfile>();
        
        // Fortnite (Epic Games)
        var fnPaths = new[]
        {
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "Epic Games", "Fortnite"),
            @"D:\Epic Games\Fortnite",
            @"C:\Games\Fortnite",
            @"D:\Games\Fortnite",
        };
        foreach (var path in fnPaths)
        {
            var exe = Path.Combine(path, "FortniteGame", "Binaries", "Win64", "FortniteClient-Win64-Shipping.exe");
            if (File.Exists(exe))
            {
                detected.Add(new GameProfile
                {
                    Name = "Fortnite",
                    ExePath = exe,
                    ExeName = "FortniteClient-Win64-Shipping.exe",
                    Launcher = "Epic",
                    AutoApply = true,
                    DefenderExclusion = true,
                    AdditionalPaths = { path, Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "Epic Games") },
                    CpuConfig = new CpuConfig { Priority = "High" },
                    GpuConfig = new GpuConfig { UltraLowLatency = true, VSyncOff = true, MaxPrerenderedFrames = 1 }
                });
                break;
            }
        }
        
        // Steam games
        var steamPath = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), "Steam");
        if (Directory.Exists(steamPath))
        {
            var steamApps = Path.Combine(steamPath, "steamapps", "common");
            if (Directory.Exists(steamApps))
            {
                foreach (var dir in Directory.GetDirectories(steamApps))
                {
                    var name = Path.GetFileName(dir);
                    var exes = Directory.GetFiles(dir, "*.exe", SearchOption.TopDirectoryOnly)
                        .Where(f => !f.Contains("unins") && !f.Contains("UnityCrashHandler") && !f.Contains("CrashReport"))
                        .Take(1).ToList();
                    
                    if (exes.Any())
                    {
                        detected.Add(new GameProfile
                        {
                            Name = name,
                            ExePath = exes[0],
                            ExeName = Path.GetFileName(exes[0]),
                            Launcher = "Steam",
                            AutoApply = false,
                            AdditionalPaths = { dir },
                            CpuConfig = new CpuConfig { Priority = "High" },
                            GpuConfig = new GpuConfig { UltraLowLatency = true, VSyncOff = true }
                        });
                    }
                }
            }
        }
        
        return detected;
    }
    
    private static string SanitizeFileName(string name)
    {
        foreach (var c in Path.GetInvalidFileNameChars())
            name = name.Replace(c, '_');
        return name;
    }
}
