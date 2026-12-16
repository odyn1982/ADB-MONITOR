using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

// A thin launcher. ADB Monitor remains a Windows PowerShell 5.1 application.
internal static class Launcher
{
    [STAThread]
    private static int Main(string[] args)
    {
        bool check = args.Length == 1 && args[0] == "--check";
        if (!check && args.Length != 0) return 64;
        try
        {
            string root = AppDomain.CurrentDomain.BaseDirectory;
            string script = Path.Combine(root, "adb_monitor.ps1");
            string engine = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
            if (!File.Exists(script)) throw new FileNotFoundException("Missing adb_monitor.ps1", script);
            var info = new ProcessStartInfo(engine) {
                WorkingDirectory = root,
                UseShellExecute = false,
                CreateNoWindow = true,
                Arguments = "-NoLogo -NoProfile -STA " + (check
                    ? "-NonInteractive -Command \"$e=$null; $null=[Management.Automation.Language.Parser]::ParseFile($env:ADB_MONITOR_FILE,[ref]$null,[ref]$e); if($e.Count){exit 2}; exit 0\""
                    : "-File \"" + script + "\"")
            };
            info.EnvironmentVariables["ADB_MONITOR_FILE"] = script;
            using (Process monitor = Process.Start(info))
            {
                if (!check) return 0;
                if (monitor.WaitForExit(30000)) return monitor.ExitCode;
                monitor.Kill();
                return 3;
            }
        }
        catch (Exception ex)
        {
            if (!check) MessageBox.Show(ex.Message, "ADB Monitor", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
