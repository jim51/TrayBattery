param([switch]$Check,[switch]$Tray)
$ErrorActionPreference='Stop'
if(!$Check){
    $created=$false
    $instance=[Threading.Mutex]::new($false,'Local\jim51.TrayBattery',[ref]$created)
    if(!$created){
        if(!$Tray){Add-Type -AssemblyName System.Windows.Forms; [Windows.Forms.MessageBox]::Show('TrayBattery is already running. Click its tray icon.') | Out-Null}
        return
    }
}
Add-Type -AssemblyName PresentationFramework
$scan={
    $ErrorActionPreference='Stop'
    $key='{104EA319-6EE2-4701-BD47-8DDBF425BBE5} 2'
    $devices=@(Get-PnpDevice -PresentOnly | Where-Object InstanceId -Match '^BTH(LE)?ENUM\\')
    if(!$devices.Count){return}
    $groups=@{}
    foreach($prop in ($devices | Get-PnpDeviceProperty -KeyName $key,'DEVPKEY_Device_ContainerId')){
        if(!$groups.ContainsKey($prop.InstanceId)){$groups[$prop.InstanceId]=@{}}
        $groups[$prop.InstanceId][$prop.KeyName]=$prop.Data
    }
    $rows=foreach($device in $devices){
        $p=$groups[$device.InstanceId]
        if(!$p){continue}
        $id=$p['DEVPKEY_Device_ContainerId']
        if(!$id -or $id -eq [guid]::Empty){$id=$device.InstanceId}
        [pscustomobject]@{Id=$id;Name=$device.FriendlyName;Main=$device.InstanceId -match '\\Dev_';Level=$p[$key]}
    }
    foreach($group in ($rows | Group-Object Id)){
        $main=$group.Group | Where-Object Main | Select-Object -First 1
        $source=$group.Group | Where-Object {$null -ne $_.Level -and $_.Level -ge 0 -and $_.Level -le 100} | Select-Object -First 1
        if($source){
            [pscustomobject]@{Name=$main.Name ?? $source.Name;Level=$source.Level}
        }
    }
}
$zh=(Get-UICulture).TwoLetterISOLanguageName -eq 'zh'
$caption=if($zh){'藍牙電量'}else{'TrayBattery'}
$empty=if($zh){'目前沒有裝置回報電量'}else{'No battery readings'}
$loading=if($zh){'正在讀取裝置…'}else{'Reading devices…'}
$closeText=if($zh){'關閉'}else{'Exit'}
$hideText=if($zh){'縮到系統匣'}else{'Hide to tray'}
$showText=if($zh){'顯示藍牙電量'}else{'Show batteries'}
$exitText=if($zh){'結束'}else{'Exit'}
$updated=if($zh){'查詢'}else{'Checked'}
[xml]$xml=@"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Title="$caption" ShowInTaskbar="False" Width="202" SizeToContent="Height" WindowStyle="None" ResizeMode="CanMinimize" Topmost="True" AllowsTransparency="True" Background="Transparent" FontFamily="Microsoft JhengHei UI" Foreground="#F3F7FF">
<Border Background="#F51A2231" BorderBrush="#425165" BorderThickness="1" CornerRadius="10" Padding="11,6,11,9">
<StackPanel>
<DockPanel Name="Header"><Button Name="CloseBtn" DockPanel.Dock="Right" Background="Transparent" BorderThickness="0" Foreground="#BED0E1" FontSize="18" Width="26" Content="×" ToolTip="$closeText"/><Button Name="MinBtn" DockPanel.Dock="Right" Background="Transparent" BorderThickness="0" Foreground="#BED0E1" FontSize="16" Width="26" Content="−" ToolTip="$hideText"/><TextBlock Text="$caption" FontSize="13" FontWeight="Bold" VerticalAlignment="Center"/></DockPanel>
<StackPanel Name="List"/>
<TextBlock Name="Info" Foreground="#AEBED1" Margin="0,5,0,0" FontSize="11" Text="$loading"/>
</StackPanel></Border></Window>
"@
$win=[Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($xml))
$list=$win.FindName('List')
$info=$win.FindName('Info')
$area=[Windows.SystemParameters]::WorkArea
$win.Left=$area.Right-$win.Width-18
$win.Top=$area.Top+22
$win.FindName('Header').Add_MouseLeftButtonDown({$win.DragMove()})
$win.FindName('CloseBtn').Add_Click({$win.Close()})
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @"
using System.Runtime.InteropServices;
public static class IconHandles {
    [DllImport("user32.dll")] public static extern bool DestroyIcon(System.IntPtr icon);
}
"@
$notify=[Windows.Forms.NotifyIcon]::new()
$menu=[Windows.Forms.ContextMenuStrip]::new()
$notify.ContextMenuStrip=$menu
function Restore-Panel {
    $win.WindowState='Normal'
    $win.Show()
    [void]$win.Activate()
}
$menu.Items.Add($showText).Add_Click({Restore-Panel})
$menu.Items.Add($exitText).Add_Click({$win.Close()})
$notify.Add_MouseClick({param($sender,$eventArgs)
    if($eventArgs.Button -eq 'Left'){Restore-Panel}
})
$win.FindName('MinBtn').Add_Click({$win.Hide()})
$win.Add_StateChanged({if($win.WindowState -eq 'Minimized'){$win.Hide()}})
$frame=[Windows.Threading.DispatcherFrame]::new()
$win.Add_Closed({$frame.Continue=$false})
function Set-BatteryIcon($level,[string]$tip){
    $notify.Text=$tip.Substring(0,[Math]::Min(63,$tip.Length))
    $label=if($null -eq $level){'–'}else{"$level%"}
    if($script:lastLabel -eq $label){return}
    $bmp=[Drawing.Bitmap]::new(32,32)
    $g=[Drawing.Graphics]::FromImage($bmp)
    $path=[Drawing.Drawing2D.GraphicsPath]::new()
    $matrix=[Drawing.Drawing2D.Matrix]::new()
    $font=[Drawing.FontFamily]::new('Arial')
    try{
        $bg=if($null -eq $level){'#CBD5E1'}elseif($level -le 20){'#FFB574'}else{'#65E6C1'}
        $g.Clear([Drawing.ColorTranslator]::FromHtml($bg))
        $g.SmoothingMode='AntiAlias'
        $path.AddString($label,$font,1,32,[Drawing.PointF]::Empty,[Drawing.StringFormat]::GenericTypographic)
        $r=$path.GetBounds()
        $height=if($null -eq $level){4}else{23}
        $matrix.Translate(16,(32-$height)/2)
        $matrix.Scale(29/$r.Width,$height/$r.Height)
        $matrix.Translate(-$r.X-$r.Width/2,-$r.Y)
        $path.Transform($matrix)
        $g.FillPath([Drawing.Brushes]::Black,$path)
        $handle=$bmp.GetHicon()
        try{$icon=[Drawing.Icon]::FromHandle($handle).Clone()}finally{[void][IconHandles]::DestroyIcon($handle)}
        $previous=$notify.Icon
        $notify.Icon=$icon
        if($previous){$previous.Dispose()}
        $script:lastLabel=$label
    }finally{
        $font.Dispose()
        $matrix.Dispose()
        $path.Dispose()
        $g.Dispose()
        $bmp.Dispose()
    }
}
Set-BatteryIcon $null $loading

function Show-Levels($items){
    $items=@($items | Where-Object {$null -ne $_.Level -and $_.Level -ge 0 -and $_.Level -le 100})
    $lowest=$items | Sort-Object Level | Select-Object -First 1
    if($lowest){
        Set-BatteryIcon $lowest.Level ("$caption " + (($items | Sort-Object Level | ForEach-Object {"$($_.Level)% $($_.Name)"}) -join ' · '))
    }else{Set-BatteryIcon $null $empty}
    $list.Children.Clear()
    foreach($item in ($items | Sort-Object Level -Descending)){
        $line=[Windows.Controls.DockPanel]::new()
        $line.Margin='0,4,0,4'
        $value=[Windows.Controls.TextBlock]::new()
        $value.Text="$($item.Level)%"
        $value.Foreground=if($item.Level -le 20){'#FFB574'}else{'#65E6C1'}
        $value.FontWeight='Bold'
        [Windows.Controls.DockPanel]::SetDock($value,'Right')
        $name=[Windows.Controls.TextBlock]::new()
        $name.Text=$item.Name
        $name.TextTrimming='CharacterEllipsis'
        $name.ToolTip=$item.Name
        [void]$line.Children.Add($value)
        [void]$line.Children.Add($name)
        [void]$list.Children.Add($line)
        $bar=[Windows.Controls.ProgressBar]::new()
        $bar.Height=5
        $bar.BorderThickness='0'
        $bar.Background='#39465A'
        $bar.Foreground=$value.Foreground
        $bar.Value=$item.Level
        [void]$list.Children.Add($bar)
    }
    $info.Text=if(@($items).Count){"$updated $(Get-Date -Format HH:mm:ss)"}else{$empty}
}
$worker=[powershell]::Create()
$timer=[Windows.Threading.DispatcherTimer]::new()
$timer.Interval=[timespan]::FromMilliseconds(500)
$script:next=[datetime]::MinValue
$timer.Add_Tick({
    if(!$script:job -and [datetime]::Now -ge $script:next){
        $worker.Commands.Clear()
        $worker.Streams.Error.Clear()
        [void]$worker.AddScript($scan.ToString())
        $script:job=$worker.BeginInvoke()
    }
    if($script:job -and $script:job.IsCompleted){
        try{
            $items=@($worker.EndInvoke($script:job))
            if($worker.HadErrors){throw 'Scan failed'}
            Show-Levels $items
            if($Check){$script:result=$items | ConvertTo-Json -Compress}
        }catch{
            $list.Children.Clear()
            $info.Text=if($zh){'讀取失敗，稍後重試'}else{'Read failed. Retrying…'}
            Set-BatteryIcon $null $info.Text
            if($Check){$script:failure=$_}
        }
        $script:job=$null
        $script:next=[datetime]::Now.AddSeconds(10)
        if($Check){$win.Close()}
    }
})
if($Check){
    Show-Levels @([pscustomobject]@{Name='test';Level=0},[pscustomobject]@{Name='none';Level=$null})
    if($list.Children.Count -ne 2 -or $list.Children[0].Children[0].Text -ne '0%'){throw 'Render failed'}
    if($script:lastLabel -ne '0%'){throw 'zero'}
    Show-Levels @([pscustomobject]@{Name='full';Level=100})
    if($script:lastLabel -ne '100%'){throw 'full'}
    Show-Levels @([pscustomobject]@{Name='full';Level=100},[pscustomobject]@{Name='low';Level=98})
    if($script:lastLabel -ne '98%'){throw 'multiple'}
    Show-Levels @()
    if($script:lastLabel -ne '–'){throw 'empty'}
    if($list.Children.Count){throw 'Clear failed'}
    $win.Opacity=0
}
$timer.Start()
try{
    $notify.Visible=!$Check
    if(!$Tray -or $Check){$win.Show()}
    if($Check){
        $win.FindName('MinBtn').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        if($win.IsVisible){throw 'hide'}
        $menu.Items[0].PerformClick()
        if(!$win.IsVisible){throw 'restore'}
        $win.Hide()
    }
    [Windows.Threading.Dispatcher]::PushFrame($frame)
}finally{
    $timer.Stop()
    $notify.Visible=$false
    $notify.Icon.Dispose()
    $notify.Dispose()
    $menu.Dispose()
    $worker.Dispose()
}
if($Check){if($script:failure){throw $script:failure};$script:result}
