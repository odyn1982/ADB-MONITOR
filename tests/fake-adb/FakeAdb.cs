using System;
using System.IO;
using System.Text;
using System.Threading;

// Stands in for adb.exe in tests. It never talks to a phone: every answer comes from rules.txt next to the program.
// One rule in a line:  part of the command | delay in ms | exit code | file or text to print
internal static class FakeAdb
{
    private static int Main()
    {
        string folder = AppDomain.CurrentDomain.BaseDirectory;
        string command = Arguments(Environment.CommandLine);
        Log(Path.Combine(folder, "calls.log"), command);

        int delay = 20, code = 0;
        string answer = "";
        string rules = Path.Combine(folder, "rules.txt");
        if (File.Exists(rules))
        {
            foreach (string line in File.ReadAllLines(rules))
            {
                string[] part = line.Split(new[] { '|' }, 4);
                if (part.Length < 4 || command.IndexOf(part[0], StringComparison.Ordinal) < 0) continue;
                delay = Int32.Parse(part[1]);
                code = Int32.Parse(part[2]);
                answer = part[3];
                break;
            }
        }
        if (command.StartsWith("track-devices", StringComparison.Ordinal))
        {
            // The real command works until the server stops.
            Print(folder, "devices.txt");
            Thread.Sleep(Timeout.Infinite);
        }
        Thread.Sleep(delay);
        if (answer.Length > 0) Print(folder, answer);
        return code;
    }

    private static string Arguments(string line)
    {
        int end = line.StartsWith("\"", StringComparison.Ordinal) ? line.IndexOf('"', 1) + 1 : line.IndexOf(' ');
        return end <= 0 || end >= line.Length ? "" : line.Substring(end).TrimStart(' ');
    }

    private static void Print(string folder, string answer)
    {
        string path = Path.Combine(folder, answer);
        byte[] data = File.Exists(path) ? File.ReadAllBytes(path) : Encoding.UTF8.GetBytes(answer + "\n");
        using (Stream output = Console.OpenStandardOutput())
        {
            output.Write(data, 0, data.Length);
            output.Flush();
        }
    }

    private static void Log(string path, string command)
    {
        string line = DateTime.Now.ToString("HH:mm:ss.fff ") + (command.Length > 160 ? command.Substring(0, 160) : command) + "\r\n";
        for (int attempt = 0; attempt < 5; attempt++)
        {
            try { File.AppendAllText(path, line); return; }
            catch (IOException) { Thread.Sleep(10); } // another copy writes at the same moment
        }
    }
}
