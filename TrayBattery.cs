using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Threading;
using Forms = System.Windows.Forms;
using Media = System.Windows.Media;

[assembly: AssemblyVersion("1.1.1.0")]
[assembly: AssemblyProduct("TrayBattery")]

sealed class TrayBattery
{
    static string T(string en, string zh)
    {
        return CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "zh" ? zh : en;
    }

    readonly Window panel;
    readonly StackPanel list;
    readonly TextBlock info;
    readonly Forms.NotifyIcon tray = new Forms.NotifyIcon();
    readonly Forms.ContextMenuStrip menu = new Forms.ContextMenuStrip();
    readonly DispatcherTimer timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(10) };
    int? shown;
    bool closed;

    TrayBattery()
    {
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("Panel.xaml"))
        using (var reader = new StreamReader(stream))
        {
            panel = (Window)XamlReader.Parse(reader.ReadToEnd()
                .Replace("TrayBattery", T("TrayBattery", "藍牙電量"))
                .Replace("Hide to tray", T("Hide to tray", "縮到系統匣"))
                .Replace("Exit", T("Exit", "關閉"))
                .Replace("Reading devices…", T("Reading devices…", "正在讀取裝置…")));
        }
        list = (StackPanel)panel.FindName("List");
        info = (TextBlock)panel.FindName("Info");
        panel.Left = SystemParameters.WorkArea.Right - panel.Width - 18;
        panel.Top = SystemParameters.WorkArea.Top + 22;
        ((DockPanel)panel.FindName("Header")).MouseLeftButtonDown += delegate { panel.DragMove(); };
        ((Button)panel.FindName("MinBtn")).Click += delegate { panel.Hide(); };
        ((Button)panel.FindName("CloseBtn")).Click += delegate { panel.Close(); };
        panel.StateChanged += delegate { if (panel.WindowState == WindowState.Minimized) panel.Hide(); };
        panel.Closed += delegate { closed = true; Application.Current.Shutdown(); };
        menu.Items.Add(T("Show batteries", "顯示藍牙電量"), null, delegate { Show(); });
        menu.Items.Add(T("Exit", "結束"), null, delegate { panel.Close(); });
        tray.ContextMenuStrip = menu;
        tray.MouseClick += (s, e) => { if (e.Button == Forms.MouseButtons.Left) Show(); };
        timer.Tick += delegate { Refresh(); };
        SetIcon(null, info.Text);
    }

    void Show()
    {
        panel.WindowState = WindowState.Normal;
        panel.Show();
        panel.Activate();
    }

    [DllImport("user32.dll")]
    static extern bool DestroyIcon(IntPtr icon);

    void SetIcon(int? level, string tip)
    {
        tray.Text = tip.Substring(0, Math.Min(63, tip.Length));
        if (tray.Icon != null && level == shown) return;
        using (var image = new Bitmap(32, 32))
        using (var g = Graphics.FromImage(image))
        using (var path = new GraphicsPath())
        using (var matrix = new Matrix())
        using (var font = new FontFamily("Arial"))
        using (var format = StringFormat.GenericTypographic)
        {
            g.Clear(ColorTranslator.FromHtml(!level.HasValue ? "#CBD5E1" : level <= 20 ? "#FFB574" : "#65E6C1"));
            g.SmoothingMode = SmoothingMode.AntiAlias;
            path.AddString(level.HasValue ? level + "%" : "–", font, 1, 32, PointF.Empty, format);
            var bounds = path.GetBounds();
            float h = level.HasValue ? 23 : 4;
            matrix.Translate(16, (32-h)/2);
            matrix.Scale(29/bounds.Width, h/bounds.Height);
            matrix.Translate(-bounds.X-bounds.Width/2, -bounds.Y);
            path.Transform(matrix);
            g.FillPath(Brushes.Black, path);
            var handle = image.GetHicon();
            var previous = tray.Icon;
            try { tray.Icon = (Icon)Icon.FromHandle(handle).Clone(); }
            finally { DestroyIcon(handle); }
            if (previous != null) previous.Dispose();
            shown = level;
        }
    }

    void Render(Dictionary<string,int> readings)
    {
        list.Children.Clear();
        var rows = readings.Where(x => x.Value >= 0 && x.Value <= 100).OrderBy(x => x.Value).ToArray();
        if (rows.Length == 0)
        {
            info.Text = T("No battery readings", "目前沒有裝置回報電量");
            SetIcon(null, info.Text);
            return;
        }
        SetIcon(rows[0].Value, panel.Title + " " + string.Join(" · ", rows.Select(x => x.Value + "% " + x.Key)));
        foreach (var row in rows)
        {
            var color = (Media.Brush)new Media.BrushConverter().ConvertFromString(row.Value <= 20 ? "#FFB574" : "#65E6C1");
            var line = new DockPanel { Margin = new Thickness(0,4,0,4) };
            var value = new TextBlock { Text = row.Value + "%", Foreground = color, FontWeight = FontWeights.Bold };
            DockPanel.SetDock(value, Dock.Right);
            line.Children.Add(value);
            line.Children.Add(new TextBlock { Text = row.Key, ToolTip = row.Key, TextTrimming = TextTrimming.CharacterEllipsis });
            list.Children.Add(line);
            list.Children.Add(new ProgressBar { Height = 5, BorderThickness = new Thickness(0), Value = row.Value,
                Foreground = color, Background = new Media.SolidColorBrush(Media.Color.FromRgb(57,70,90)) });
        }
        info.Text = T("Checked ", "查詢 ") + DateTime.Now.ToString("HH:mm:ss");
    }

    async void Refresh()
    {
        timer.Stop();
        try
        {
            var result = await Task.Run(() => Bluetooth.Scan());
            if (!closed) Render(result);
        }
        catch (Exception)
        {
            if (closed) return;
            list.Children.Clear();
            info.Text = T("Read failed. Retrying…", "讀取失敗，稍後重試");
            SetIcon(null, info.Text);
        }
        if (!closed) timer.Start();
    }

    int Check()
    {
        Render(new Dictionary<string,int> { {"zero",0}, {"full",100}, {"invalid",101} });
        if (shown != 0 || list.Children.Count != 4) return 2;
        Render(new Dictionary<string,int> { {"full",100} });
        if (shown != 100) return 3;
        Render(new Dictionary<string,int>());
        if (shown != null || list.Children.Count != 0) return 4;
        var online = Guid.NewGuid();
        var devices = new[] {
            new Bluetooth.Device { ContainerId = Guid.NewGuid(), Name = "offline", Level = 1 },
            new Bluetooth.Device { ContainerId = online, Name = "online", Level = 80 },
            new Bluetooth.Device { Name = "unknown", Level = 2 },
            new Bluetooth.Device { ContainerId = online, Name = "missing" }
        };
        Render(Bluetooth.ConnectedReadings(devices, id => id == online || id == Guid.Empty));
        if (shown != 80 || list.Children.Count != 2) return 7;
        Render(Bluetooth.ConnectedReadings(devices, id => false));
        if (shown != null || list.Children.Count != 0) return 8;
        using (var icon = tray.Icon.ToBitmap())
            if (icon.GetPixel(0, 0).ToArgb() != ColorTranslator.FromHtml("#CBD5E1").ToArgb()) return 9;
        panel.Opacity = 0;
        Show();
        panel.Hide();
        if (panel.IsVisible) return 5;
        Show();
        if (!panel.IsVisible) return 6;
        Render(Bluetooth.Scan());
        Console.WriteLine(tray.Text);
        return 0;
    }

    [STAThread]
    static int Main(string[] args)
    {
        bool check = args.Contains("-Check"), hidden = args.Contains("-Tray");
        bool created;
        using (var mutex = new Mutex(false, check ? null : @"Local\jim51.TrayBattery", out created))
        {
            if (!created)
            {
                if (!hidden) MessageBox.Show(T("Already running. Click the tray icon.", "程式已執行，請點選系統匣圖示。"), "TrayBattery");
                return 0;
            }
            var app = new Application { ShutdownMode = ShutdownMode.OnExplicitShutdown };
            var widget = new TrayBattery();
            try
            {
                if (check) return widget.Check();
                app.Startup += delegate {
                    widget.tray.Visible = true;
                    if (!hidden) widget.Show();
                    widget.Refresh();
                };
                return app.Run();
            }
            finally
            {
                widget.timer.Stop();
                widget.tray.Visible = false;
                widget.tray.Icon.Dispose();
                widget.tray.Dispose();
                widget.menu.Dispose();
            }
        }
    }
}
