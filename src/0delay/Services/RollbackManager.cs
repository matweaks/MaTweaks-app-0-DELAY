using System.Runtime.InteropServices;

namespace ZeroDelay.Services;

public class RollbackManager
{
    private readonly string _backupDir;
    private readonly PowerShellEngine _engine;
    
    [DllImport("srclient.dll")]
    private static extern int SRSetRestorePointW(ref RestorePointInfo info, ref StatemgrStatus status);
    
    [StructLayout(LayoutKind.Sequential)]
    private struct RestorePointInfo
    {
        public int dwEventType;
        public int dwRestorePtType;
        public long llSequenceNumber;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)]
        public string szDescription;
    }
    
    [StructLayout(LayoutKind.Sequential)]
    private struct StatemgrStatus
    {
        public int nStatus;
        public long llSequenceNumber;
    }
    
    private const int BEGIN_SYSTEM_CHANGE = 100;
    private const int APPLICATION_INSTALL = 20;
    
    public RollbackManager(string backupDir, PowerShellEngine engine)
    {
        _backupDir = backupDir;
        _engine = engine;
    }
    
    public bool CreateSystemRestorePoint()
    {
        try
        {
            var info = new RestorePointInfo
            {
                dwEventType = BEGIN_SYSTEM_CHANGE,
                dwRestorePtType = APPLICATION_INSTALL,
                llSequenceNumber = 0,
                szDescription = "0DELAY - Pre-Optimization Restore Point"
            };
            
            var status = new StatemgrStatus();
            int result = SRSetRestorePointW(ref info, ref status);
            
            if (result == 0)
            {
                _engine.Log("System Restore Point created successfully", "OK");
                return true;
            }
            else
            {
                _engine.Log($"System Restore Point failed (code {result})", "WARN");
                return false;
            }
        }
        catch (Exception ex)
        {
            _engine.Log($"System Restore Point creation failed: {ex.Message}", "WARN");
            return false;
        }
    }
    
    public List<string> GetBackupFiles()
    {
        if (!Directory.Exists(_backupDir)) return new List<string>();
        return Directory.GetFiles(_backupDir, "*.reg").OrderByDescending(f => f).ToList();
    }
    
    public bool RestoreFromBackup(string backupFile)
    {
        try
        {
            var process = System.Diagnostics.Process.Start("reg", $"import \"{backupFile}\"");
            process?.WaitForExit();
            var success = process?.ExitCode == 0;
            _engine.Log($"Restored: {Path.GetFileName(backupFile)} {(success ? "OK" : "FAILED")}",
                success ? "OK" : "ERROR");
            return success;
        }
        catch (Exception ex)
        {
            _engine.Log($"Restore failed: {ex.Message}", "ERROR");
            return false;
        }
    }
    
    public bool RestoreAllBackups()
    {
        var files = GetBackupFiles();
        var restored = 0;
        
        foreach (var file in files)
        {
            if (RestoreFromBackup(file)) restored++;
        }
        
        _engine.Log($"Rollback: Restored {restored}/{files.Count} backups", restored > 0 ? "OK" : "WARN");
        
        // Reset power plan
        try
        {
            System.Diagnostics.Process.Start("powercfg", "/setactive 381b4222-f694-41f0-9685-ff5bb260df2e");
        }
        catch { }
        
        return restored == files.Count;
    }
    
    public Dictionary<string, bool> RunHealthCheck()
    {
        var checks = new Dictionary<string, bool>();
        
        // Check if admin
        var principal = new System.Security.Principal.WindowsPrincipal(
            System.Security.Principal.WindowsIdentity.GetCurrent());
        checks["Admin Rights"] = principal.IsInRole(System.Security.Principal.WindowsBuiltInRole.Administrator);
        
        // Check NVIDIA driver
        try
        {
            var gpus = new System.Management.ManagementObjectSearcher("SELECT * FROM Win32_VideoController WHERE Name LIKE '%NVIDIA%'");
            checks["NVIDIA GPU"] = gpus.Get().Count > 0;
        }
        catch { checks["NVIDIA GPU"] = false; }
        
        // Check timer resolution
        try
        {
            var process = System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo
            {
                FileName = "powershell",
                Arguments = "-Command \"$min=[uint32]0;$max=[uint32]0;$cur=[uint32]0;Add-Type -MemberDefinition '[DllImport(\\\"ntdll.dll\\\")] public static extern int NtQueryTimerResolution(out uint min, out uint max, out uint cur);' -Name NtQHC -Namespace HC -ErrorAction SilentlyContinue;[HC.NtQHC]::NtQueryTimerResolution([ref]$min,[ref]$max,[ref]$cur)|Out-Null;Write-Host ([math]::Round($cur/10000.0,3))\"",
                RedirectStandardOutput = true,
                UseShellExecute = false,
                CreateNoWindow = true
            });
            var output = process?.StandardOutput.ReadToEnd()?.Trim() ?? "";
            checks["Timer <= 1ms"] = double.TryParse(output, out var t) && t <= 1.0;
        }
        catch { checks["Timer <= 1ms"] = false; }
        
        // Check Power Plan
        try
        {
            var pp = System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo
            {
                FileName = "powercfg",
                Arguments = "/getactivescheme",
                RedirectStandardOutput = true,
                UseShellExecute = false,
                CreateNoWindow = true
            });
            pp?.WaitForExit(3000);
            var ppOutput = pp?.StandardOutput.ReadToEnd() ?? "";
            checks["Ultimate/High Performance"] = 
                ppOutput.Contains("Ultimate") || 
                ppOutput.Contains("eccellenti") ||
                ppOutput.Contains("elevate") ||
                ppOutput.Contains("High performance");
        }
        catch { checks["Ultimate/High Performance"] = false; }
        
        foreach (var (check, passed) in checks)
        {
            _engine.Log($"Health Check: {check} = {(passed ? "PASS" : "FAIL")}", passed ? "OK" : "WARN");
        }
        
        return checks;
    }
}
