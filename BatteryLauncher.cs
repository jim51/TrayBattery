using System;
using System.IO;
using System.Diagnostics;
using System.Windows.Forms;
class BatteryLauncher {
    static void Main(string[] args) {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string script = Path.Combine(dir, "Battery.ps1");
        try {
            if (!File.Exists(script)) throw new FileNotFoundException(script);
            var info = new ProcessStartInfo(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"PowerShell\7\pwsh.exe"));
            info.UseShellExecute = false;
            info.CreateNoWindow = true;
            info.WorkingDirectory = dir;
            info.Arguments = "-NoLogo -NoProfile -NonInteractive -STA -File \"" + script + "\"" +
                (args.Length == 1 && args[0] == "-Tray" ? " -Tray" : "");
            Process.Start(info).Dispose();
        } catch(Exception ex) { MessageBox.Show(ex.Message, "Bluetooth Battery"); }
    }
}
