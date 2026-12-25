using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Windows.Forms;

// A thin launcher. ADB Monitor remains a Windows PowerShell 5.1 application.
internal static class Launcher
{
    // The program needs about this long to stop with an error, e.g. when a policy of the organization blocks scripts.
    private const int WatchMilliseconds = 5000;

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
            if (!File.Exists(script)) throw new FileNotFoundException(Text("Brak pliku adb_monitor.ps1 obok programu.", "adb_monitor.ps1 is missing next to the program."), script);
            var info = new ProcessStartInfo(engine) {
                WorkingDirectory = root,
                UseShellExecute = false,
                CreateNoWindow = true,
                // The same arguments as in the shortcuts: the default policy of Windows does not run scripts.
                // It applies to this process only; a policy set by the organization still wins.
                Arguments = "-NoLogo -NoProfile -STA -ExecutionPolicy Bypass " + (check
                    ? "-NonInteractive -Command \"$e=$null; $null=[Management.Automation.Language.Parser]::ParseFile($env:ADB_MONITOR_FILE,[ref]$null,[ref]$e); if($e.Count){exit 2}; exit 0\""
                    : "-File \"" + script + "\"")
            };
            info.EnvironmentVariables["ADB_MONITOR_FILE"] = script;
            using (Process monitor = Process.Start(info))
            {
                if (!check)
                {
                    if (!monitor.WaitForExit(WatchMilliseconds) || monitor.ExitCode == 0) return 0;
                    Show(Text("ADB Monitor nie uruchomił się (kod " + monitor.ExitCode + ").\n\nJeśli to komputer firmowy, skrypty PowerShell może blokować administrator. W innym przypadku zainstaluj program ponownie.",
                              "ADB Monitor did not start (code " + monitor.ExitCode + ").\n\nOn a work computer the administrator may block PowerShell scripts. Otherwise install the program again."));
                    return 4;
                }
                if (monitor.WaitForExit(30000)) return monitor.ExitCode;
                monitor.Kill();
                return 3;
            }
        }
        catch (Exception ex)
        {
            if (!check) Show(ex.Message);
            return 1;
        }
    }

    private static string Text(string polish, string english)
    {
        return CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "pl" ? polish : english;
    }

    private static void Show(string message)
    {
        // Lets the smoke test read the message instead of waiting for a click.
        string log = Environment.GetEnvironmentVariable("ADB_MONITOR_LAUNCHER_LOG");
        if (!String.IsNullOrEmpty(log)) { File.WriteAllText(log, message); return; }
        MessageBox.Show(message, "ADB Monitor", MessageBoxButtons.OK, MessageBoxIcon.Error);
    }
}
